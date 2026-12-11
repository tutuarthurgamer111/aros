#!/bin/sh
# Monta a ISO do ArOS. Roda como root num container Alpine privilegiado.
set -eu
SRC=$(cd "$(dirname "$0")" && pwd)
R=/build/rootfs
ISO=/build/iso
OUT=$SRC/out
BRANCH=v3.25
MIRROR=https://dl-cdn.alpinelinux.org/alpine/$BRANCH
CLAUDE_KEY_SHA=395759c1f7449ef4cdef305a42e820f3c766d6090d142634ebdb049f113168b6

apk add --no-cache squashfs-tools xorriso grub grub-bios grub-efi mtools rsvg-convert font-dejavu

# imagens das telas de ligar/desligar (entram na ISO e na atualizacao)
ART=/tmp/art
mkdir -p $ART
rsvg-convert -w 160 -h 160 $SRC/rootfs/usr/share/icons/hicolor/scalable/apps/aros.svg -o $ART/logo.png
words() {
    echo "<svg xmlns='http://www.w3.org/2000/svg' width='600' height='70'><text x='300' y='48' text-anchor='middle' font-family='DejaVu Sans' font-size='34' fill='#f5f7fb'>$2</text></svg>" |
        rsvg-convert -o $ART/$1.png
}
words welcome "Bem-vindo ao ArOS"
words bye "Desligando..."

mkdir -p $R/etc/apk/keys $R/dev $R/proc $ISO/boot/grub $ISO/aros $OUT
wget -O /tmp/claude-code.rsa.pub https://downloads.claude.ai/keys/claude-code.rsa.pub
echo "$CLAUDE_KEY_SHA  /tmp/claude-code.rsa.pub" | sha256sum -c -
cp /etc/apk/keys/* $R/etc/apk/keys/
printf '%s\n' $MIRROR/main $MIRROR/community > $R/etc/apk/repositories
cp /etc/resolv.conf $R/etc/resolv.conf

# o grub vai na imagem so para o instalador: nao gerar grub.cfg automaticamente
echo 'disable_trigger=1' > $R/etc/update-grub.conf

mount --bind /dev $R/dev
mount -t proc proc $R/proc
trap 'umount $R/dev $R/proc 2>/dev/null || true' EXIT

VARIANT=${VARIANT:-vm}
PKGS=$(cat $SRC/packages.txt)
if [ $VARIANT = pc ]; then
    PKGS="$(grep -v '^linux-firmware-none$' $SRC/packages.txt) $(cat $SRC/packages-pc.txt)"
fi
apk add --root $R --initdb --no-cache $PKGS

cp -a $SRC/rootfs/. $R/
cp /tmp/claude-code.rsa.pub $R/usr/share/aros/claude/
cp $ART/*.png $R/usr/share/plymouth/themes/aros/
chown -R root:root $R/etc $R/usr/share/aros $R/usr/share/applications

# Usuario (senha "aros"), autologin pelo SDDM
chroot $R adduser -D -s /bin/bash -g "ArOS" aros
echo 'aros:aros' | chroot $R chpasswd
for g in wheel video audio input netdev plugdev; do
    chroot $R addgroup aros $g 2>/dev/null || true
done
echo '%wheel ALL=(ALL:ALL) ALL' > $R/etc/sudoers.d/wheel
chmod 440 $R/etc/sudoers.d/wheel
mkdir -p $R/home/aros/Desktop
cp $R/usr/share/applications/aros-install.desktop $R/home/aros/Desktop/
chmod +x $R/usr/bin/aros-* $R/home/aros/Desktop/*.desktop $R/etc/local.d/*.start
chroot $R chown -R aros:aros /home/aros

ln -sf /usr/share/zoneinfo/America/Sao_Paulo $R/etc/localtime
echo 'America/Sao_Paulo' > $R/etc/timezone
echo aros > $R/etc/hostname
echo "${BUILD:-0}" > $R/etc/aros-version
echo "$VARIANT" > $R/etc/aros-variant
# pacote de atualizacao: o mesmo que a ISO instala, para sistemas ja instalados
rm -rf /tmp/up && mkdir -p /tmp/up
cp -r $SRC/rootfs $SRC/packages.txt $SRC/packages-pc.txt /tmp/up/
echo "${BUILD:-0}" > /tmp/up/version
cp $ART/*.png /tmp/up/rootfs/usr/share/plymouth/themes/aros/
tar -czf $OUT/aros-update.tar.gz -C /tmp/up .
cp $OUT/aros-update.tar.gz $R/usr/share/aros/
printf '127.0.0.1 localhost aros\n::1 localhost\n' > $R/etc/hosts

svc() { level=$1; shift; for s; do chroot $R rc-update add $s $level; done; }
svc sysinit devfs dmesg udev udev-trigger udev-settle cgroups
svc boot modules sysctl hostname bootmisc hwclock
svc default dbus elogind networkmanager sddm open-vm-tools local
svc shutdown mount-ro killprocs

chroot $R flatpak remote-add --if-not-exists flathub \
    https://dl.flathub.org/repo/flathub.flatpakrepo

# ---- emagrecimento ----
find $R/usr/share/locale -mindepth 1 -maxdepth 1 -type d \
    ! -name 'pt' ! -name 'pt_BR' -exec rm -rf {} +
find $R/usr/lib -name 'langpack-*.xpi' ! -name '*pt-BR*' -delete
rm -rf $R/usr/include $R/usr/share/man $R/usr/share/doc $R/var/cache/apk/*
find $R/usr/lib -name '*.a' -delete

KVER=$(ls $R/lib/modules | head -n1)
D=$R/lib/modules/$KVER/kernel/drivers
[ $VARIANT = pc ] || rm -rf $D/media $D/infiniband $D/net/wireless $D/staging $D/isdn $D/comedi \
       $D/iio $D/gpu/drm/amd $D/gpu/drm/nouveau $D/gpu/drm/i915 \
       $D/gpu/drm/xe $D/gpu/drm/radeon
chroot $R depmod $KVER

# ---- initramfs com o nosso init ----
chroot $R mkinitfs -c /etc/mkinitfs/aros.conf \
    -i /usr/share/aros/init -o /boot/initramfs-aros $KVER
cp $R/boot/vmlinuz-lts $ISO/boot/vmlinuz
cp $R/boot/initramfs-aros $ISO/boot/initramfs
cp $SRC/grub.cfg $ISO/boot/grub/grub.cfg

grep -qs '^CONFIG_ANDROID_BINDER_IPC=[ym]' $R/boot/config* && echo 'kernel com binder (Waydroid)' > $OUT/binder.txt || echo 'kernel SEM binder' > $OUT/binder.txt

# Relatorio do que entrou
{
    echo "kernel: $KVER"
    if find $R/usr/lib -type d -name i386-windows | grep -q .; then
        echo "wine: apps Windows de 32 e 64 bits"
    else
        echo "wine: SOMENTE 64 bits"
    fi
    apk info --root $R -v | grep -E '^(plasma-desktop|firefox-esr|wine|flatpak)-[0-9]'
    du -sh $R
    cat $OUT/binder.txt
} 2>&1 | tee $OUT/relatorio.txt

umount $R/dev $R/proc
: > $R/etc/resolv.conf
mksquashfs $R $ISO/aros/root.sqfs -comp zstd -Xcompression-level 19 -b 256K -noappend \
    -wildcards -e 'boot/*'

grub-mkrescue --locales= --themes= --fonts= \
    -o $OUT/aros-$VARIANT.iso $ISO -- -volid AROS
ls -lh $OUT/aros-$VARIANT.iso | tee -a $OUT/relatorio.txt
