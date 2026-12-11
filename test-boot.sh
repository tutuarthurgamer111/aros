#!/bin/bash
# Testa no QEMU: boot pela ISO, instalacao em disco inteiro e dual boot (BIOS e UEFI)
# com um "Windows" falso, conferindo que a particao dele nao muda.
set -eu
V=${1:-vm}
cd out
ISO=aros-$V.iso
xorriso -osirrox on -indev $ISO -extract /boot/vmlinuz vmlinuz -extract /boot/initramfs initramfs
LIVE=(-kernel vmlinuz -initrd initramfs -cdrom $ISO -audiodev none,id=snd0 -device intel-hda -device hda-duplex,audiodev=snd0)
UEFI=(-machine q35 -drive if=pflash,format=raw,readonly=on,file=/usr/share/OVMF/OVMF_CODE_4M.fd
      -drive if=pflash,format=raw,file=vars.fd)
: > teste.txt

run() { # nome, marca de fim, disco, args extras
    local name=$1 end=$2 disk=$3; shift 3
    sudo qemu-system-x86_64 -enable-kvm -cpu host -m 4096 -smp 4 "$@" \
        -drive file=$disk,format=raw,if=virtio \
        -vga virtio -nic user,model=e1000 -display none \
        -serial file:$name.log -monitor unix:$name.sock,server,nowait -daemonize -pidfile $name.pid
    sleep 9
    echo "screendump $PWD/$name-ligando.ppm" | sudo socat - unix-connect:$name.sock >/dev/null
    sleep 2
    sudo chmod a+r $name-ligando.ppm && convert $name-ligando.ppm $name-ligando.png || true
    for i in $(seq 1 180); do
        sudo grep -q "$end" $name.log && break
        sleep 5
    done
    echo "screendump $PWD/$name.ppm" | sudo socat - unix-connect:$name.sock >/dev/null
    sleep 5
    sudo kill "$(sudo cat $name.pid)" || true
    sleep 3
    sudo chmod a+r $name.log $name.ppm
    convert $name.ppm $name.png
    echo "== $name" | tee -a teste.txt
    grep -a "TESTE" $name.log | tee -a teste.txt || true
}
check() { grep -q "$2" $1.log || { echo "FALHOU: $1 sem '$2'" | tee -a teste.txt; exit 1; }; }

fake_windows() { # disco, bios|uefi
    rm -f $1; truncate -s 32G $1
    if [ $2 = bios ]; then
        printf 'label: dos\nstart=2048, size=4GiB, type=7, bootable\n' | sfdisk -q $1
        local n=1
    else
        printf 'label: gpt\nsize=100MiB, type=C12A7328-F81F-11D2-BA4B-00A0C93EC93B\nsize=4GiB, type=EBD0A0A2-B9E5-4433-87C0-68B6B72699C7\n' | sfdisk -q $1
        local n=2
    fi
    local L; L=$(sudo losetup -fP --show $1); mkdir -p m
    sudo mkfs.ntfs -q -f ${L}p$n
    sudo mount ${L}p$n m; echo falso | sudo tee m/bootmgr >/dev/null; sudo umount m
    if [ $2 = uefi ]; then
        sudo mkfs.vfat -F32 ${L}p1 >/dev/null
        sudo mount ${L}p1 m; sudo mkdir -p m/EFI/Microsoft/Boot
        echo falso | sudo tee m/EFI/Microsoft/Boot/bootmgfw.efi >/dev/null; sudo umount m
    fi
    sudo losetup -d $L
}
win_hash() { # disco, numero da particao
    local L; L=$(sudo losetup -fP --show $1); sudo sha256sum ${L}p$2 | cut -d' ' -f1; sudo losetup -d $L
}

run live "TESTE FIM" /dev/null "${LIVE[@]}" -append "console=ttyS0 aros.test"
check live "TESTE plasmashell: OK"
check live "TESTE claude-opcional: OK"

rm -f inteiro.img; truncate -s 20G inteiro.img
run instalar-inteiro "TESTE INSTALL FIM" inteiro.img "${LIVE[@]}" -append "console=ttyS0 aros.test aros.testinstall"
check instalar-inteiro "TESTE instalacao: OK"
# disco aumentado depois de instalado: o sistema deve esticar a particao
truncate -s 26G inteiro.img
run disco-inteiro "TESTE FIM" inteiro.img
check disco-inteiro "TESTE atualizacao: OK"
check disco-inteiro "TESTE disco-cresceu: OK"
check disco-inteiro "TESTE plasmashell: OK"

for fw in bios uefi; do
    n=1; extra=()
    if [ $fw = uefi ]; then n=2; cp /usr/share/OVMF/OVMF_VARS_4M.fd vars.fd; extra=("${UEFI[@]}"); fi
    fake_windows dual.img $fw
    before=$(win_hash dual.img $n)
    run instalar-dual-$fw "TESTE INSTALL FIM" dual.img "${extra[@]}" "${LIVE[@]}" -append "console=ttyS0 aros.test aros.testdual"
    check instalar-dual-$fw "TESTE instalacao: OK"
    check instalar-dual-$fw "TESTE menu-windows: OK"
    [ "$before" = "$(win_hash dual.img $n)" ] || { echo "FALHOU: particao do Windows mudou ($fw)" | tee -a teste.txt; exit 1; }
    echo "TESTE particao-windows-intacta $fw: OK" | tee -a teste.txt
    run disco-dual-$fw "TESTE FIM" dual.img "${extra[@]}"
    check disco-dual-$fw "TESTE plasmashell: OK"
done
rm -f inteiro.img dual.img vars.fd
