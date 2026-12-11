# Funcoes das janelas do ArOS (usado pelos scripts aros-*-gui).
TITLE=ArOS
SVC= OBJ= PASS=
msg()   { kdialog --title "$TITLE" --msgbox "$1"; }
fail()  { kdialog --title "$TITLE" --error "$1"; exit 1; }

# pede a senha ate acertar; cancelar encerra
ask_password() {
    text="Digite a sua senha (na ISO, a senha e aros):"
    while :; do
        PASS=$(kdialog --title "$TITLE" --password "$text") || exit 0
        printf '%s\n' "$PASS" | sudo -k -S -p '' true 2>/dev/null && return 0
        text="Senha errada. Tente de novo:"
    done
}

progress_set() { # porcentagem, texto
    [ -n "$SVC" ] || return 0
    dbus-send --session --dest="$SVC" "$OBJ" org.freedesktop.DBus.Properties.Set \
        string:org.kde.kdialog.ProgressDialog string:value "variant:int32:$1" 2>/dev/null
    dbus-send --session --dest="$SVC" "$OBJ" \
        org.kde.kdialog.ProgressDialog.setLabelText string:"$2" 2>/dev/null
}

# run_root "titulo" "entrada" comando...  : roda como root com barra de progresso.
# Linhas "@@ NN texto" do comando movem a barra. A saida completa fica em $LOG.
run_root() {
    label=$1; input=$2; shift 2
    LOG=$(mktemp); status=$(mktemp)
    set -- "$label" "$@"
    ref=$(kdialog --title "$TITLE" --progressbar "$1" 100); shift
    SVC=${ref%% *}; OBJ=${ref##* }
    { { printf '%s\n' "$PASS"; printf '%s' "$input"; } | sudo -k -S -p '' "$@" 2>&1; echo $? > "$status"; } |
        while IFS= read -r line; do
            printf '%s\n' "$line" >> "$LOG"
            case $line in
                "@@ "*) rest=${line#@@ }; progress_set "${rest%% *}" "${rest#* }" ;;
            esac
        done
    if [ -n "$SVC" ]; then
        dbus-send --session --dest="$SVC" "$OBJ" org.kde.kdialog.ProgressDialog.close 2>/dev/null
        sleep 1
        # se a janela nao fechou pelo dbus, fecha o processo dela
        pkill -u "$(id -u)" -f 'kdialog.*--progressbar' 2>/dev/null
    fi
    code=$(cat "$status"); rm -f "$status"
    return "${code:-1}"
}
show_log() { kdialog --title "$TITLE: $1" --textbox "$LOG" 700 450; }
