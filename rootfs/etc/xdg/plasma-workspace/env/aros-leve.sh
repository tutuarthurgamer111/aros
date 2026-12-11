# Sem placa de video de verdade (maquina virtual), usa o modo leve de desenho.
if grep -qiE 'vmware|qemu|innotek|virtualbox|kvm' /sys/class/dmi/id/sys_vendor /sys/class/dmi/id/product_name 2>/dev/null; then
    export QSG_RENDER_LOOP=basic
    export LP_NUM_THREADS=$(nproc)
    export KWIN_FORCE_SW_CURSOR=1
fi
