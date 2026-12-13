#!/usr/bin/env bash
# motor.sh — el motor bin/server de punta a punta, con datos temporales y el servidor de pruebas
# (srv-qa): empezar, misión, guía, responder, pistas, check, dm, siguiente, reiniciar, solución,
# salir, mapa, repaso y los errores de uso. Nunca toca tu progreso ni tu servidor.
# Uso (en la VM): bash pruebas/motor.sh
set -uo pipefail
RAIZ=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
TMP=$(mktemp -d /tmp/server-e2e.XXXXXX)
trap 'rm -rf "$TMP"' EXIT
export SERVER_CT=${SERVER_CT:-srv-qa} SERVER_DATA=$TMP/datos SERVER_HOME=$TMP/home SERVER_LOCAL=$TMP/local
export SERVER_AULA=$TMP/no-existe.json
[ "$SERVER_CT" != srv ] || { echo "las pruebas no corren sobre tu servidor (srv)"; exit 2; }
S() { bash "$RAIZ/bin/server" "$@" 2>&1; }
J() { jq -r "$1" "$SERVER_DATA/server.json"; }
mal=0
espera() { local d=$1; shift; if "$@"; then echo "  ✔ $d"; else echo "  ✘ $d"; mal=$(( mal + 1 )); fi; }
tiene() { grep -q -- "$2" <<< "$1"; }

ssh-keygen -q -t ed25519 -N '' -f "$TMP/llave" -C prueba
# en_act 'CÓDIGO' → código del reto en curso (para resolverlo como lo haría el operador)
en_act() {
    ( source "$RAIZ/bin/server"
      prueba_ssh() { ssh -i "$TMP/llave" -o IdentitiesOnly=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
                         -o BatchMode=yes -o LogLevel=ERROR "$CUENTA@$(srv_ip)" "$@"; }
      en_srv "install -d -o $CUENTA -g $CUENTA -m 700 /home/$CUENTA/.ssh
              grep -qs prueba /home/$CUENTA/.ssh/authorized_keys || echo '$(cat "$TMP/llave.pub")' >> /home/$CUENTA/.ssh/authorized_keys
              chown $CUENTA:$CUENTA /home/$CUENTA/.ssh/authorized_keys; chmod 600 /home/$CUENTA/.ssh/authorized_keys" >/dev/null
      en_actual "$1" )
}
resolver_todo() {
    local tot n tipo
    tot=$(en_act 'echo ${#OBJ_TXT[@]}')
    for (( n = 1; n <= tot; n++ )); do
        tipo=$(en_act "printf '%s' \"\${OBJ_TIPO[$n]:-tarea}\"")
        if [ "$tipo" = pregunta ]; then S responder "$n" "$(en_act "resolver_$n")" >/dev/null
        else en_act "resolver_$n" >/dev/null 2>&1; fi
    done
}

echo "══ sin reto"
out=$(S); espera "server solo muestra la ayuda y el mapa" tiene "$out" "server empezar"
out=$(S check); espera "check sin reto avisa" tiene "$out" "no hay un reto en curso"
out=$(S empezar --libre pantallazo); espera "no deja empezar en libre lo que no hizo guiado" tiene "$out" "modo guiado"

echo "══ el pantallazo (guiado)"
out=$(S empezar); espera "empezar elige el pantallazo" [ "$(J .actual.reto)" = pantallazo ]
espera "en modo guiado" [ "$(J .actual.modo)" = guiado ]
espera "muestra la misión con los objetivos" tiene "$out" "Objetivos"
espera "muestra cómo entrar" tiene "$out" "ssh alumno@"
espera "escribió el atajo ssh srv" grep -q "Host srv" "$TMP/home/ssh_config"
out=$(S empezar quien-soy); espera "no deja empezar otro con uno abierto" tiene "$out" "ya hay un reto abierto"
out=$(S guia); espera "guía: la parte 1" tiene "$out" "Guía 1/"
out=$(S guia lista); espera "guía: el índice" tiene "$out" "La guía de este reto"
out=$(S responder 2 nada-que-ver); espera "una respuesta mal" tiene "$out" "no es eso"
espera "cuenta el intento" [ "$(J '.actual.intentos["2"]')" = 1 ]
out=$(S responder 2 "$(en_act 'echo $HOST')"); espera "una respuesta bien" tiene "$out" "correcto"
out=$(S responder 1 algo); espera "responder una tarea avisa" tiene "$out" "es una tarea"
out=$(S pista); espera "pista va al primer objetivo pendiente" tiene "$out" "objetivo 1"
S pista >/dev/null
espera "la pista queda anotada (2)" [ "$(J '.actual.pistas["1"]')" = 2 ]
S check >/dev/null; rc=$?
espera "check falla sin terminar (rc=1)" [ $rc = 1 ]
out=$(S dm); espera "dm se niega con el reto abierto" tiene "$out" "DESPUÉS"
resolver_todo
out=$(S check); rc=$?
espera "check pasa con todo resuelto" [ $rc = 0 ]
espera "resultado: pista2" [ "$(J '.historial[-1].resultado')" = pista2 ]
espera "el pantallazo quedó como guiado hecho" [ "$(J '.retos.pantallazo.modos.guiado.hecho')" = true ]
out=$(S dm); espera "dm da el después" tiene "$out" "Conceptos y trampas"

echo "══ quien-soy: reiniciar y solución"
out=$(S siguiente); espera "siguiente pasa a quien-soy" [ "$(J .actual.reto)" = quien-soy ]
S responder 1 "$(en_act resolver_1)" >/dev/null
lxc exec "$SERVER_CT" -- rm -rf /srv </dev/null
out=$(S reiniciar); espera "reiniciar responde" tiene "$out" "Servidor reiniciado"
espera "reiniciar deja el servidor como al empezar" lxc exec "$SERVER_CT" -- test -d /srv </dev/null
espera "reiniciar conserva la pregunta respondida" [ "$(J '.actual.hechos["1"]')" = true ]
espera "reiniciar queda anotado" [ "$(J .actual.reinicios)" = 1 ]
out=$(S solucion); espera "solucion muestra la solución" tiene "$out" "Una solución"
espera "queda como vista" [ "$(J '.historial[-1].resultado')" = solucion ]
espera "con la solución no cuenta como hecho" [ "$(J '.retos["quien-soy"].modos.guiado.hecho // false')" = false ]

echo "══ salir, mapa y repaso"
S siguiente >/dev/null
espera "siguiente vuelve a quien-soy (no quedó hecho)" [ "$(J .actual.reto)" = quien-soy ]
out=$(S salir); espera "salir deja el reto" tiene "$out" "Dejaste el reto"
out=$(S mapa); espera "el mapa marca el pantallazo hecho" tiene "$out" "◐ pantallazo"
espera "el mapa muestra los módulos" tiene "$out" "Módulo 2"
out=$(S repaso); espera "repaso sin retos libres avisa" tiene "$out" "todavía no hay retos para repasar"
out=$(S estado); espera "estado responde" tiene "$out" "retos hechos"

lxc stop "$SERVER_CT" </dev/null >/dev/null 2>&1
echo
if [ "$mal" -eq 0 ]; then echo "Motor: sin problemas"; else echo "Motor: $mal problema(s)"; fi
[ "$mal" -eq 0 ]
