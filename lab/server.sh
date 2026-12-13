#!/usr/bin/env bash
# Puente Windows → VM: corre bin/server en la VM de lab/destino.conf. Lo usa Claude (el mentor)
# desde Git Bash, en la raíz del repo:   bash lab/server.sh <comando> [args]
set -uo pipefail
DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
[ -f "$DIR/destino.conf" ] || { echo "lab/server.sh: falta lab/destino.conf (copiá lab/destino.conf.ejemplo)" >&2; exit 2; }
# shellcheck disable=SC1090
source <(tr -d '\r' < "$DIR/destino.conf")
args=""; (( $# )) && args=$(printf '%q ' "$@")
ssh -o BatchMode=yes -o ConnectTimeout=8 -o ServerAliveInterval=15 ${SSH_OPCIONES:-} \
    "$SSH_HOST" "exec bash $RUTA_REPO/bin/server $args"
rc=$?
[ $rc -eq 255 ] && echo "lab/server.sh: sin acceso SSH a $SSH_HOST (¿VM encendida? ¿IP?)" >&2
exit $rc
