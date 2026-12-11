# Sem placa de video de verdade (maquina virtual), usa o modo leve de desenho.
if grep -qiE 'vmware|qemu|innotek|virtualbox|kvm' /sys/class/dmi/id/sys_vendor /sys/class/dmi/id/product_name 2>/dev/null; then
    export QSG_RENDER_LOOP=basic
    export LP_NUM_THREADS=$(nproc)
    export KWIN_FORCE_SW_CURSOR=1
    # o KWin desliga as animacoes sozinho sem placa de video; aqui elas ficam ligadas,
    # a nao ser que o usuario tenha desligado (aros-animacoes)
    [ -e "$HOME/.config/aros-sem-animacoes" ] || export KWIN_EFFECTS_FORCE_ANIMATIONS=1
fi
