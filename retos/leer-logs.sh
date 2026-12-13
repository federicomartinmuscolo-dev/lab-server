# Reto de lab-server · módulo 2: ¿qué pasó anoche? Leer el log de una aplicación en el servidor:
# contar errores sin agarrar de más ([ERROR] con los corchetes), el último, qué cliente falló más,
# y juntar las líneas de un cliente, también de los logs rotados (.1 y .2.gz, con zcat). Spoiler:
# contiene la solución.

RETO_ID=leer-logs
RETO_TITULO="¿Qué pasó anoche? Leer el log de una aplicación"
RETO_MODULO=2
RETO_MINUTOS=20
RETO_NUEVO="less tail -f zcat zgrep"
RETO_REQUIERE=""

_APPS=(pedidos stock turnos socios)
_CLIENTES=(norte sur centro oeste costa sierra)
_MSG_ERR=("no responde la base de datos" "tiempo de espera agotado" "pedido rechazado por el banco" "falló la conexión con el proveedor")
_MSG_INFO=("pedido recibido" "pedido enviado" "sincronización terminada" "usuario entró")

# _linea DÍA HH MM SS NIVEL CLIENTE MENSAJE → una línea del log de la app, con su clave de orden
_linea() { printf '2026-12-%02d %02d:%02d:%02d [%s] cliente=%s %s' "$1" "$2" "$3" "$4" "$5" "$6" "$7"; }

# _noche DÍA_INICIO → llena L (líneas de esa noche, de 20:00 a 07:59 del día siguiente)
_noche() {
    local d0=$1 k d h m s niv cli msg
    L=()
    for (( k = 0; k < 70; k++ )); do
        rnd 12; h=$(( (20 + R) % 24 )); d=$(( h >= 20 ? d0 : d0 + 1 )); rnd 60; m=$R; rnd 60; s=$R
        rnd 100
        if (( R < 15 )); then niv=ERROR; elegir "${_MSG_ERR[@]}"; msg=$E
        elif (( R < 30 )); then niv=WARN; msg="respuesta lenta"
        else niv=INFO; elegir "${_MSG_INFO[@]}"; msg=$E
        fi
        elegir "${_CLIENTES[@]}"; cli=$E
        L+=("$(_linea $d $h $m $s $niv "$cli" "$msg")")
    done
    # la trampa: líneas INFO que nombran ERROR en el mensaje
    L+=("$(_linea $(( d0 + 1 )) 6 15 0 INFO "${_CLIENTES[0]}" "reintento sin ERROR")")
    L+=("$(_linea $d0 22 0 0 INFO "${_CLIENTES[1]}" "se limpió la cola de ERROR")")
    # el cliente con más errores: le sumo 6 seguros (con ~12 errores al azar entre 6 clientes, no empata)
    for k in 1 2 3 4 5 6; do L+=("$(_linea $(( d0 + 1 )) 2 $(( 10 + k )) 0 ERROR "$PEOR" "no responde la base de datos")"); done
    mapfile -t L < <(printf '%s\n' "${L[@]}" | sort)
}

plan() {
    elegir telar-app telar-web01; HOST=$E
    elegir "${_APPS[@]}"; APP=$E
    elegir "${_CLIENTES[@]:2}"; PEOR=$E
    elegir "${_CLIENTES[@]}"; CLI=$E
    _noche 12; HOY=("${L[@]}")
    if (( NIVEL >= 1 )); then _noche 11; AYER=("${L[@]}"); _noche 10; ANTES=("${L[@]}"); else AYER=(); ANTES=(); fi
    local t; t=$(printf '%s\n' "${HOY[@]}" | grep -c '\[ERROR\]'); N_ERR=$t
    ULT=$(printf '%s\n' "${HOY[@]}" | grep '\[ERROR\]' | tail -n 1 | cut -c12-16)
    # el que más errores tuvo anoche (con los 4 seguros siempre es PEOR; si empata, PEOR igual gana por los 4)
    TOP=$(printf '%s\n' "${HOY[@]}" | grep '\[ERROR\]' | grep -oE 'cliente=[a-z]+' | sort | uniq -c | sort -rn | head -n 1 | grep -oE '[a-z]+$')
    SALIDA="/home/$CUENTA/errores-$CLI.txt"
    ESPERADO=$(printf '%s\n' "${ANTES[@]}" "${AYER[@]}" "${HOY[@]}" | sed '/^$/d' | grep '\[ERROR\]' | grep "cliente=$CLI ")
    [ -n "$ESPERADO" ] && ESPERADO+=$'\n'

    OBJ_TXT[1]="¿Cuántos errores (líneas de nivel ERROR) tuvo $APP anoche, en /var/log/$APP/$APP.log?"
    OBJ_TIPO[1]=pregunta
    OBJ_TXT[2]="¿A qué hora fue el ÚLTIMO error de anoche? (HH:MM)"
    OBJ_TIPO[2]=pregunta
    OBJ_TXT[3]="¿Qué cliente tuvo más errores anoche?"
    OBJ_TIPO[3]=pregunta
    if (( NIVEL == 0 )); then
        OBJ_TXT[4]="El proveedor pide los errores del cliente $CLI: guardalos (las líneas enteras, en el orden del log) en ~/errores-$CLI.txt."
    else
        OBJ_TXT[4]="El proveedor pide los errores del cliente $CLI de los TRES días que hay ($APP.log, $APP.log.1 y $APP.log.2.gz): guardalos en ~/errores-$CLI.txt, del más viejo al más nuevo."
    fi
    OBJ_TIPO[4]=tarea

    PISTA1[1]="¿Todas las líneas que dicen ERROR son de nivel ERROR? Mirá cómo está escrito el nivel."
    PISTA2[1]="grep -c '\\[ERROR\\]' /var/log/$APP/$APP.log  (los corchetes, escapados: el nivel va entre [ ])"
    PISTA1[2]="El log está en orden de tiempo. ¿Cuál de los errores es el de más abajo?"
    PISTA2[2]="grep '\\[ERROR\\]' … | tail -n 1"
    PISTA1[3]="Quedate con los errores, de ellos con el cliente, y contá cuántas veces aparece cada uno."
    PISTA2[3]="grep '\\[ERROR\\]' … | grep -oE 'cliente=[a-z]+' | sort | uniq -c | sort -rn"
    PISTA1[4]="Dos filtros: nivel ERROR y ese cliente.$( (( NIVEL >= 1 )) && echo " Y el .gz no se lee con cat: ¿cuál es el cat para comprimidos?")"
    PISTA2[4]="grep '\\[ERROR\\]' … | grep 'cliente=$CLI ' > ~/errores-$CLI.txt$( (( NIVEL >= 1 )) && echo "   · para los tres: zcat $APP.log.2.gz; cat $APP.log.1 $APP.log  (en ese orden) y el mismo filtro")"
    SOL[1]="  grep -c '\\[ERROR\\]' /var/log/$APP/$APP.log      → $N_ERR
      # con grep -c ERROR también cuentan las líneas INFO que dicen ERROR en el mensaje"
    SOL[2]="  grep '\\[ERROR\\]' /var/log/$APP/$APP.log | tail -n 1      → $ULT"
    SOL[3]="  grep '\\[ERROR\\]' /var/log/$APP/$APP.log | grep -oE 'cliente=[a-z]+' | sort | uniq -c | sort -rn | head -n 1   → $TOP"
    if (( NIVEL == 0 )); then
        SOL[4]="  grep '\\[ERROR\\]' /var/log/$APP/$APP.log | grep 'cliente=$CLI ' > ~/errores-$CLI.txt"
    else
        SOL[4]="  cd /var/log/$APP
  { zcat $APP.log.2.gz; cat $APP.log.1 $APP.log; } | grep '\\[ERROR\\]' | grep 'cliente=$CLI ' > ~/errores-$CLI.txt
      # o: zgrep -h '\\[ERROR\\]' $APP.log.2.gz $APP.log.1 $APP.log | grep 'cliente=$CLI '   (zgrep lee los dos tipos)"
    fi
    VARIANTE="$HOST · $APP · $N_ERR errores · último $ULT · peor $TOP · cliente pedido $CLI"
}

preparar() {
    srv_nombre "$HOST"
    en_srv "install -d -o syslog -g adm -m 755 /var/log/$APP"
    printf '%s\n' "${HOY[@]}" | srv_archivo "/var/log/$APP/$APP.log" syslog:adm 640
    if (( NIVEL >= 1 )); then
        printf '%s\n' "${AYER[@]}" | srv_archivo "/var/log/$APP/$APP.log.1" syslog:adm 640
        printf '%s\n' "${ANTES[@]}" | lxc exec "$CT" -- bash -c "gzip -c > /var/log/$APP/$APP.log.2.gz; chown syslog:adm /var/log/$APP/$APP.log.2.gz; chmod 640 /var/log/$APP/$APP.log.2.gz"
    fi
}

historia() {
    cat <<EOF
Marta: "Anoche $APP anduvo mal y hoy a la mañana los de ventas no paraban de llamar. Antes de
abrirle un reclamo al proveedor quiero los números: cuántos errores hubo, cuándo fue el último,
qué cliente sufrió más. Y mandale al proveedor los errores de $CLI, que se quejó por escrito."
EOF
}

GUIA_TIT[1]="Recorrer un log: less, head, tail"
guia_1() {
    cat <<'EOF'
Un log de servidor puede tener miles de líneas. Para mirarlo:

   less /var/log/pedidos/pedidos.log     para recorrerlo: flechas, espacio (página), g (principio),
                                         G (final), /texto (buscar), n (siguiente), q (salir)
   head -n 20 …                          las primeras 20
   tail -n 20 …                          las últimas 20 (lo más nuevo: los logs crecen hacia abajo)

Y una que vas a usar todos los días, aunque hoy no la necesites:

   tail -f /var/log/pedidos/pedidos.log  se queda MIRANDO: cada línea nueva aparece al instante.
                                         Ctrl+C para cortar. Es lo que se hace mientras alguien
                                         reproduce un problema: "probá ahora" y mirás qué se escribe.
EOF
}

GUIA_TIT[2]="Filtrar y contar sin agarrar de más"
guia_2() {
    cat <<'EOF'
Las líneas de esta aplicación tienen esta forma:

   2026-12-13 02:14:33 [ERROR] cliente=norte no responde la base de datos
   └ fecha     └ hora   └ nivel  └ el cliente  └ el mensaje

La trampa de siempre (la viste en sed-direcciones): ERROR aparece también en mensajes de otras
líneas ("reintento sin ERROR"). Anclate a la estructura: el nivel va entre corchetes, y en una
regex los corchetes se escapan:

   grep -c '\[ERROR\]' pedidos.log              cuántas
   grep '\[ERROR\]' pedidos.log | tail -n 1     la última
   grep '\[ERROR\]' pedidos.log | grep -oE 'cliente=[a-z]+' | sort | uniq -c | sort -rn
                                                cuántas por cliente, la peor arriba

Con cliente=norte pasa algo parecido: si hubiera un cliente "norte2", 'cliente=norte' lo agarra.
'cliente=norte ' (con el espacio) no.
EOF
}

GUIA_TIT[3]="Los logs rotados: .1, .2.gz y zcat"
guia_3() {
    cat <<'EOF'
Si los logs crecieran para siempre, llenarían el disco. Un programa (logrotate) los rota cada día
o cada semana:

   pedidos.log          el de ahora
   pedidos.log.1        el anterior, tal cual
   pedidos.log.2.gz     el de antes, comprimido (gzip)
   …                    hasta cierta cantidad: los más viejos se borran

Un .gz no se lee con cat (sale basura). Sus primos para comprimidos:

   zcat pedidos.log.2.gz           como cat
   zgrep PATRÓN pedidos.log.2.gz   como grep (y también lee los que no están comprimidos)

Para juntar varios en orden, del más viejo al más nuevo:

   { zcat pedidos.log.2.gz; cat pedidos.log.1 pedidos.log; } | grep …

Las llaves { } agrupan los comandos: todo lo que imprimen sale por el mismo | .
EOF
}

verificar_1() { resp_num "los errores de anoche" "$N_ERR" 0; }
verificar_2() { resp_eq "la hora del último error" "$ULT" "${ULT}hs" "$ULT hs"; }
verificar_3() { resp_eq "el cliente con más errores" "$TOP" "cliente=$TOP"; }
verificar_4() {
    if ! en_srv "test -f $SALIDA"; then fail "~/errores-$CLI.txt" "el archivo en tu carpeta del servidor" "no está"; return; fi
    local enc; enc=$(en_srv "cat $SALIDA; printf x"); enc=${enc%x}
    if [ "$enc" = "$ESPERADO" ]; then pass "~/errores-$CLI.txt tiene los errores de $CLI, en orden"
    else
        local ne nf; ne=$(printf '%s' "$ESPERADO" | grep -c .); nf=$(printf '%s' "$enc" | grep -c .)
        fail "~/errores-$CLI.txt tiene los errores de $CLI, en orden" "$ne líneas" "$nf líneas$( [ "$ne" = "$nf" ] && echo " (otras, o en otro orden)")"
    fi
}

resolver_1() { echo "$N_ERR"; }
resolver_2() { echo "$ULT"; }
resolver_3() { echo "$TOP"; }
resolver_4() {
    en_srv_como "$CUENTA" "cd /var/log/$APP && { [ -f $APP.log.2.gz ] && zcat $APP.log.2.gz; cat $APP.log.1 2>/dev/null; cat $APP.log; } | grep '\[ERROR\]' | grep 'cliente=$CLI ' > ~/errores-$CLI.txt"
}
mutante_1() { en_srv "grep -c ERROR /var/log/$APP/$APP.log"; }                       # agarra los INFO que dicen ERROR
mutante_2() { printf '%s\n' "${HOY[@]}" | grep '\[ERROR\]' | head -n 1 | cut -c12-16; }  # el primero
mutante_3() { printf '%s\n' "${HOY[@]}" | grep -oE 'cliente=[a-z]+' | sort | uniq -c | sort -rn | grep -oE '[a-z]+$' | grep -vx "$TOP" | head -n 1; }  # contó todas las líneas, no los errores
mutante_4() {
    if (( NIVEL == 0 )); then en_srv_como "$CUENTA" "grep 'cliente=$CLI' /var/log/$APP/$APP.log > ~/errores-$CLI.txt"   # todas las del cliente
    else en_srv_como "$CUENTA" "grep '\[ERROR\]' /var/log/$APP/$APP.log | grep 'cliente=$CLI ' > ~/errores-$CLI.txt"; fi   # solo el de anoche
}

pista3_4() { echo "Del manual:"; echo; man_extracto zcat '^ *zcat' '^ *$' 6; man_opcion grep -h 3; }

despues() {
    cat <<EOF
- less para recorrer, tail -n para lo último, tail -f para mirar en vivo.
- Anclate a la estructura del log: '\[ERROR\]' y 'cliente=x ' en vez de ERROR y x a secas.
- sort | uniq -c | sort -rn: el ranking de siempre, ahora para decidir a quién llamar primero.
- Los logs rotan: .1 tal cual, .2.gz comprimido. zcat y zgrep leen los .gz.
- { a; b; } | … junta la salida de varios comandos en un solo caño.
Para explorar: man less → /^ *F (seguir el archivo como tail -f, desde less) · man logrotate (cómo
se decide cuándo rota y cuántos guarda: /etc/logrotate.d/).
Variante: $VARIANTE
EOF
}

preguntas() {
    cat <<'EOF'
¿Por qué grep -c ERROR da más que grep -c '\[ERROR\]'?
Si mañana el log rota, ¿dónde va a estar lo de anoche? ¿Con qué lo leerías dentro de dos días?
¿Para qué sirve tail -f si después igual podés leer el archivo entero?
EOF
}
