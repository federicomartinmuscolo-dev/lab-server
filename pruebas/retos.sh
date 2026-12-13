#!/usr/bin/env bash
# retos.sh — control de calidad de los retos, sobre un servidor de pruebas (srv-qa, nunca el tuyo).
# Para cada reto, cada modo (guiado, libre, repaso) y varias semillas:
#   1. recién preparado, ningún objetivo pasa (las preguntas sin responder y las tareas sin hacer)
#   2. los errores típicos (mutante_N) no pasan
#   3. la solución de referencia (resolver_N) pasa todos los objetivos
#   4. hay historia, guía (en guiado), pistas 1 y 2 por objetivo, solución, después y preguntas
# Uso (en la VM): bash pruebas/retos.sh [reto] [semillas]
set -uo pipefail
RAIZ=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
TMP=$(mktemp -d /tmp/server-qa.XXXXXX)
trap 'rm -rf "$TMP"' EXIT
export SERVER_CT=${SERVER_CT:-srv-qa} SERVER_DATA=$TMP/datos SERVER_HOME=$TMP/home SERVER_LOCAL=$TMP/local SERVER_LIBRE=1
mkdir -p "$SERVER_DATA" "$SERVER_HOME" "$SERVER_LOCAL"
# shellcheck source=../bin/server
source "$RAIZ/bin/server"
[ "$CT" != srv ] || { echo "las pruebas no corren sobre tu servidor (srv)"; exit 2; }

ssh-keygen -q -t ed25519 -N '' -f "$TMP/llave" -C prueba
prueba_ssh() {
    ssh -i "$TMP/llave" -o IdentitiesOnly=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
        -o BatchMode=yes -o ConnectTimeout=8 -o LogLevel=ERROR "$CUENTA@$(srv_ip)" "$@"
}
prueba_scp() {
    scp -q -i "$TMP/llave" -o IdentitiesOnly=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
        -o BatchMode=yes -o ConnectTimeout=8 -o LogLevel=ERROR "$@"
}
export -f prueba_ssh prueba_scp; export TMP

mal=0; salas=0
reportar() { echo "  ✘ $*"; mal=$(( mal + 1 )); }

evaluar() {   # ID NIVEL SEMILLA N RESP → cantidad de fallas
    local out
    out=$(RESP=$5 en_reto "$1" "$2" "$3" "_PASS=0; _FAIL=0; verificar_$4; echo \"[RESUMEN] pass=\$_PASS fail=\$_FAIL\"" 2>&1)
    local f; f=$(sed -n 's/^\[RESUMEN\] pass=[0-9]* fail=\([0-9]*\)$/\1/p' <<< "$out")
    [ -n "$f" ] || { echo "ERROR"; printf '%s\n' "$out" >&2; return; }
    echo "$f"
}
tiene_fn() { en_reto "$1" "$2" "$3" "declare -F $4 >/dev/null"; }

probar() {   # ID NIVEL SEMILLA
    local id=$1 nv=$2 s=$3 tot n tipo f r
    srv_restaurar || { reportar "$id: no pude restaurar $CT"; return; }
    en_reto "$id" "$nv" "$s" preparar >/dev/null 2>&1 || { reportar "$id nivel $nv semilla $s: preparar falló"; return; }
    en_srv "install -d -o $CUENTA -g $CUENTA -m 700 /home/$CUENTA/.ssh
            echo '$(cat "$TMP/llave.pub")' >> /home/$CUENTA/.ssh/authorized_keys
            chown $CUENTA:$CUENTA /home/$CUENTA/.ssh/authorized_keys; chmod 600 /home/$CUENTA/.ssh/authorized_keys" >/dev/null
    tot=$(en_reto "$id" "$nv" "$s" 'echo ${#OBJ_TXT[@]}')
    (( tot > 0 )) || { reportar "$id: no tiene objetivos"; return; }
    # 1. sin hacer nada: todos los objetivos, antes de resolver ninguno
    for (( n = 1; n <= tot; n++ )); do
        f=$(evaluar "$id" "$nv" "$s" "$n" "")
        [ "$f" != 0 ] || reportar "$id nivel $nv semilla $s: el objetivo $n pasa sin hacer nada"
        [ "$f" != ERROR ] || reportar "$id nivel $nv semilla $s: verificar_$n terminó con error"
    done
    for (( n = 1; n <= tot; n++ )); do
        tipo=$(en_reto "$id" "$nv" "$s" "printf '%s' \"\${OBJ_TIPO[$n]:-tarea}\"")
        # 2. el error típico
        if tiene_fn "$id" "$nv" "$s" "mutante_$n"; then
            if [ "$tipo" = pregunta ]; then
                r=$(en_reto "$id" "$nv" "$s" "mutante_$n" 2>/dev/null)
                f=$(evaluar "$id" "$nv" "$s" "$n" "$r")
            else
                en_reto "$id" "$nv" "$s" "mutante_$n" >/dev/null 2>&1
                f=$(evaluar "$id" "$nv" "$s" "$n" "")
            fi
            [ "$f" != 0 ] || reportar "$id nivel $nv semilla $s: el error típico del objetivo $n pasa"
        fi
        # 3. la referencia
        tiene_fn "$id" "$nv" "$s" "resolver_$n" || { reportar "$id: falta resolver_$n"; continue; }
        if [ "$tipo" = pregunta ]; then
            r=$(en_reto "$id" "$nv" "$s" "resolver_$n" 2>/dev/null)
            f=$(evaluar "$id" "$nv" "$s" "$n" "$r")
        else
            en_reto "$id" "$nv" "$s" "resolver_$n" >/dev/null 2>&1
            f=$(evaluar "$id" "$nv" "$s" "$n" "")
        fi
        if [ "$f" = 0 ]; then salas=$(( salas + 1 )); else
            reportar "$id nivel $nv semilla $s: la referencia no pasa el objetivo $n"
            RESP=${r:-} en_reto "$id" "$nv" "$s" "RESP=\${r:-}; verificar_$n" 2>&1 | grep FAIL -A2 | sed 's/^/      /'
        fi
        # 4. pistas
        [ -n "$(en_reto "$id" "$nv" "$s" "printf '%s' \"\${PISTA1[$n]:-}\${PISTA2[$n]:-}\"")" ] \
            || reportar "$id: el objetivo $n no tiene pistas 1 y 2"
        [ -n "$(en_reto "$id" "$nv" "$s" "printf '%s' \"\${SOL[$n]:-}\"")" ] || reportar "$id: el objetivo $n no tiene solución"
        if tiene_fn "$id" "$nv" "$s" "pista3_$n"; then
            [ "$(en_reto "$id" "$nv" "$s" "pista3_$n" | grep -c .)" -ge 3 ] || reportar "$id: la pista 3 del objetivo $n no trae el manual"
        fi
    done
    # la mismas consignas en el mismo orden (la semilla manda)
    [ "$(en_reto "$id" "$nv" "$s" 'printf "%s|" "${OBJ_TXT[@]}"')" = "$(en_reto "$id" "$nv" "$s" 'printf "%s|" "${OBJ_TXT[@]}"')" ] \
        || reportar "$id: el plan no es determinístico"
}

revisar_textos() {   # ID
    local id=$1 k
    for fn in historia despues preguntas; do
        [ -n "$(en_reto "$id" 0 1 "$fn" 2>/dev/null)" ] || reportar "$id: $fn está vacío"
    done
    k=$(en_reto "$id" 0 1 'echo ${#GUIA_TIT[@]}')
    (( k > 0 )) || reportar "$id: no tiene guía"
    for (( g = 1; g <= k; g++ )); do
        [ -n "$(en_reto "$id" 0 1 "guia_$g" 2>/dev/null)" ] || reportar "$id: la parte $g de la guía está vacía"
    done
}

semillas=${2:-3}
srv_base
for id in $(if [ -n "${1:-}" ]; then echo "$1"; else retos_orden; fi); do
    echo "══ $id"
    revisar_textos "$id"
    niveles="0 1 2"; [ "$(reto_meta "$id" RETO_SOLO_GUIADO)" = 1 ] && niveles=0
    for nv in $niveles; do
        for (( k = 0; k < semillas; k++ )); do probar "$id" "$nv" $(( 1000 + nv * 7919 + k * 104729 )); done
    done
done
lxcn stop "$CT" >/dev/null 2>&1
echo
echo "Objetivos resueltos por la referencia: $salas · problemas: $mal"
[ "$mal" -eq 0 ]
