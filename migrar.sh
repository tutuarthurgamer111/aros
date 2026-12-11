#!/bin/sh
# Transforma um ClaudeOS (build 8) ja instalado em ArOS, sem ISO. Rode com sudo.
# O usuario e a senha continuam os mesmos.
set -eu
[ "$(id -u)" = 0 ] || { echo "Rode assim: sudo sh migrar.sh"; exit 1; }
[ -f /etc/claudeos-variant ] || { echo "Este nao e um ClaudeOS instalado no disco."; exit 1; }
REPO=tutuarthurgamer111/aros
MIN=103   # primeiro build que aceita o usuario antigo
V=$(cat /etc/claudeos-variant)
U=$(awk -F: '$3>=1000 && $3<60000 {print $1; exit}' /etc/passwd)
H=/home/$U
apk add -U curl python3
# o pacote de atualizacao e igual nas versoes vm e pc: vale a ultima aprovada de qualquer uma
while :; do
    TAG=$(curl -fsSL --max-time 30 "https://api.github.com/repos/$REPO/releases?per_page=60" | python3 -I -c '
import json, sys
t = [r["tag_name"] for r in json.load(sys.stdin) if not r["prerelease"]]
t = [x for x in t if int(x.split("-")[1]) >= int(sys.argv[1])]
print(max(t, key=lambda x: (int(x.split("-")[1]), x.endswith("-" + sys.argv[2]))) if t else "")' "$MIN" "$V") || TAG=
    [ -n "$TAG" ] && break
    echo "$(date +%H:%M)  nenhuma versao aprovada ainda. Olho de novo em 3 minutos (Ctrl+C para parar)."
    sleep 180
done
NEW=$(echo "$TAG" | cut -d- -f2)
echo "Usando o build $NEW. Atualizando..."
tmp=$(mktemp -d)
curl -fL -o "$tmp/aros-update.tar.gz" "https://github.com/$REPO/releases/download/$TAG/aros-update.tar.gz"
tar -xzf "$tmp/aros-update.tar.gz" -C "$tmp"
echo "$V" > /etc/aros-variant
sh "$tmp/rootfs/usr/bin/aros-apply-update" "$tmp/aros-update.tar.gz"

# tira o que era do nome antigo
rm -f /usr/bin/claudeos-* /etc/xdg/autostart/claudeos-*.desktop /usr/share/applications/claudeos-*.desktop \
    /usr/share/kglobalaccel/claudeos-*.desktop /etc/local.d/claudeos-*.start /etc/profile.d/claudeos.sh \
    /etc/mkinitfs/claudeos.conf /etc/mkinitfs/features.d/claudeos.modules /etc/claudeos-* "$H"/Desktop/claudeos-*.desktop
rm -rf /usr/share/claudeos /usr/share/aurorae/themes/ClaudeOS /usr/share/plasma/look-and-feel/claudeos
sed -i 's/claudeos/aros/g' /etc/mkinitfs/mkinitfs.conf /etc/hosts
sed -i 's/ClaudeOS/ArOS/g' /boot/grub/grub.cfg
echo aros > /etc/hostname
su "$U" -c "kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key theme __aurorae__svg__ArOS"
su "$U" -c "kwriteconfig6 --file ksplashrc --group KSplash --key Theme aros"
rm -f "$H/.config/claudeos-firstlogin" "$H/.config/aros-firstlogin"
rm -rf "$tmp"
echo "Pronto: agora e ArOS (build $NEW). Reinicie. O usuario continua '$U'."
