# Reto de lab-server · módulo 1: ¿le queda lugar? Disco (df -h), memoria (free -h) y qué ocupa
# cada carpeta (du -sh), con las trampas de ls -l en carpetas, las carpetas ocultas y los
# archivos "huecos" que dicen pesar mucho y no ocupan nada. Spoiler: contiene la solución.

RETO_ID=recursos
RETO_TITULO="¿Le queda lugar? Disco, memoria y qué ocupa cada carpeta"
RETO_MODULO=1
RETO_MINUTOS=15
RETO_NUEVO="df free du"
RETO_REQUIERE=""

_CARPETAS=(pedidos stock facturas socios turnos fotos)

plan() {
    elegir telar-web01 telar-app telar-datos; HOST=$E
    local -a c; tomar _CARPETAS $(( NIVEL == 0 ? 3 : 4 )) c
    CARP=("${c[@]}")
    GANA=${c[0]}
    # tamaños en MB: lo que se va a crear en cada carpeta ("nombre:MB …", .oculta para la carpeta oculta)
    declare -gA ARCH=()
    rnd_entre 45 60; local g=$R
    if (( NIVEL == 0 )); then
        ARCH[$GANA]="backup.tar:$g"
        rnd_entre 15 25; ARCH[${c[1]}]="base.db:$R"
        rnd_entre 3 8;   ARCH[${c[2]}]="notas.txt:$R"
    else
        # la que gana tiene muchos archivos medianos; otra, un solo archivo grande (pero menos en total)
        local k t="" s=0
        for k in 1 2 3 4 5 6; do rnd_entre 8 10; t+="parte-$k.dat:$R "; s=$(( s + R )); done
        ARCH[$GANA]=$t
        rnd_entre 30 $(( s - 10 )); ARCH[${c[1]}]="volcado.sql:$R"
        rnd_entre 3 8; ARCH[${c[2]}]="notas.txt:$R"
        rnd_entre 2 5; ARCH[${c[3]}]="leeme.txt:$R"
        if (( NIVEL >= 2 )); then
            # lo grande de la que gana está en una carpeta oculta; y en otra hay un archivo hueco de 2 GB
            ARCH[$GANA]="${t// / .cache/}"; ARCH[$GANA]=".cache/${ARCH[$GANA]% .cache/}"
            ARCH[${c[2]}]+=" disco-virtual.img:hueco"
        fi
    fi
    TOTAL=0
    local x v
    for x in "${CARP[@]}"; do for v in ${ARCH[$x]}; do [ "${v##*:}" = hueco ] || TOTAL=$(( TOTAL + ${v##*:} )); done; done

    OBJ_TXT[1]="¿Qué porcentaje del disco principal (el que está montado en /) está usado? (un número)"
    OBJ_TIPO[1]=pregunta
    OBJ_TXT[2]="¿Cuánta memoria RAM tiene el servidor en total, en MiB? (un número)"
    OBJ_TIPO[2]=pregunta
    OBJ_TXT[3]="En /srv/proyectos hay una carpeta por proyecto. ¿Cuál OCUPA más lugar en el disco?"
    OBJ_TIPO[3]=pregunta
    OBJ_TXT[4]="¿Cuántos MB ocupa en total /srv/proyectos? (un número; vale ±10 %)"
    OBJ_TIPO[4]=pregunta

    PISTA1[1]="Hay un comando que muestra cada disco (df: disk free) con su tamaño, lo usado y el porcentaje."
    PISTA2[1]="df -h /   → la columna Use% (o Uso%). Guía, parte 1."
    PISTA1[2]="La memoria tiene su propio comando, y se puede pedir en distintas unidades."
    PISTA2[2]="free -m (en MiB) → la columna total de la fila Mem. Guía, parte 2."
    PISTA1[3]="ls -l te dice cuánto pesa cada ARCHIVO, pero ¿y una carpeta con todo lo que tiene adentro?"
    PISTA2[3]="du -sh /srv/proyectos/* (du: disk usage; -s: un total por carpeta; -h: en K, M, G). Guía, parte 3."
    PISTA1[4]="El mismo comando de la 3, pero sobre /srv/proyectos entero."
    PISTA2[4]="du -sh /srv/proyectos, o du -sm (en MB, sin letras)."
    SOL[1]="  df -h /       → la columna Use%"
    SOL[2]="  free -m       → Mem: la columna total"
    SOL[3]="  du -sh /srv/proyectos/*      (o: du -s /srv/proyectos/* | sort -n)   → $GANA
      # ls -l /srv/proyectos dice 4.0K por carpeta: es el tamaño de la carpeta, no de su contenido$( (( NIVEL >= 2 )) && printf '\n      # en %s lo grande está en .cache (oculta); en %s hay un archivo hueco: ls -l dice 2 GB, du dice 0' "$GANA" "${c[2]}")"
    SOL[4]="  du -sh /srv/proyectos       → unos $TOTAL MB"
    VARIANTE="$HOST · gana $GANA · total $TOTAL MB · ${CARP[*]}"
}

preparar() {
    srv_nombre "$HOST"
    local x v n m
    for x in "${CARP[@]}"; do
        for v in ${ARCH[$x]}; do
            n=${v%%:*}; m=${v##*:}
            if [ "$m" = hueco ]; then
                en_srv "install -d /srv/proyectos/$x && truncate -s 2G /srv/proyectos/$x/$n"
            else
                en_srv "install -d \"\$(dirname /srv/proyectos/$x/$n)\" && fallocate -l ${m}M /srv/proyectos/$x/$n"
            fi
        done
    done
    en_srv "chown -R $CUENTA:$CUENTA /srv/proyectos"
}

historia() {
    cat <<EOF
Marta: "Me llegó un aviso de que $HOST se está quedando sin lugar. Antes de borrar nada quiero
números: cuánto disco está usado, cuánta memoria tiene, y qué proyecto de /srv/proyectos es el que
más ocupa. Y no me digas 'creo': mostrame el comando."
EOF
}

GUIA_TIT[1]="El disco: df -h"
guia_1() {
    cat <<'EOF'
df (disk free) lista los sistemas de archivos montados: cada "disco" con su tamaño y cuánto queda.

   df -h          todos, con tamaños para humanos (K, M, G)
   df -h /        solo el que tiene a / (el disco principal)

   Filesystem   Size  Used Avail Use% Mounted on
   /dev/sda1     20G  6.1G   14G  32% /
                 │     │     │    │   └ dónde está montado
                 │     │     │    └ el porcentaje usado (lo que mira cualquier alerta)
                 │     │     └ lo que queda libre
                 │     └ lo usado
                 └ el tamaño

Con LANG en castellano las columnas dicen Tamaño, Usados, Disp, Uso%. Mismo significado.
EOF
}

GUIA_TIT[2]="La memoria: free -h"
guia_2() {
    cat <<'EOF'
free muestra la memoria RAM (y el swap, la "memoria de emergencia" en disco).

   free -h        en unidades para humanos
   free -m        en MiB (números sin letras: cómodo para comparar)

                  total   used   free  shared  buff/cache  available
   Mem:            5360     88   4986       0         285       5272
                   │       │      │                   │           └ lo que realmente podés usar
                   │       │      │                   └ cache: Linux usa la RAM libre para
                   │       │      │                     acelerar el disco, y la suelta si hace falta
                   │       │      └ sin usar para nada
                   │       └ lo que usan los programas
                   └ toda la RAM

La que importa para "¿me queda memoria?" es available, no free. Un servidor con poca free y
mucha available está bien: está usando la RAM sobrante como cache.
EOF
}

GUIA_TIT[3]="Qué ocupa cada carpeta: du -sh"
guia_3() {
    cat <<'EOF'
df te dice cuánto está lleno el disco; du (disk usage) te dice QUÉ lo llena.

   du -sh /srv/proyectos          el total de esa carpeta (-s: un solo total · -h: para humanos)
   du -sh /srv/proyectos/*        un total por cada cosa de adentro
   du -sm /srv/proyectos/* | sort -n      en MB y ordenado: la más grande queda abajo

Dos trampas:

   1. ls -l de una carpeta dice 4.0K (4096): es lo que ocupa la carpeta como "índice", no lo que
      tiene adentro. Para el contenido, du.

   2. El * de bash no incluye lo oculto (lo que empieza con punto). du /srv/proyectos/x SÍ suma lo
      oculto que hay adentro de x, pero si mirás con ls no lo ves: ls -a.

Y una curiosidad que vas a ver en servidores: un archivo "hueco" (de una máquina virtual, una base
de datos) puede decir 2 GB en ls -l y ocupar casi nada: ls muestra el tamaño que DICE tener; du, lo
que realmente ocupa en el disco. Cuando el problema es el disco lleno, manda du.
EOF
}

verificar_1() { resp_num "el porcentaje usado de /" "$(en_srv "df --output=pcent / | tail -n 1 | tr -dc 0-9")" 2; }
verificar_2() {
    local t; t=$(en_srv "free -m | awk '/^Mem/ {print \$2}'")
    resp_num "la RAM total en MiB" "$t" $(( t * 3 / 100 + 1 ))
}
verificar_3() { resp_eq "la carpeta que más ocupa" "$GANA" "/srv/proyectos/$GANA" "/srv/proyectos/$GANA/"; }
verificar_4() {
    local t; t=$(en_srv "du -sm /srv/proyectos | cut -f1")
    resp_num "lo que ocupa /srv/proyectos (MB)" "$t" $(( t / 10 + 2 ))
}

resolver_1() { en_srv "df --output=pcent / | tail -n 1 | tr -dc 0-9"; }
resolver_2() { en_srv "free -m | awk '/^Mem/ {print \$2}'"; }
resolver_3() { en_srv "du -s /srv/proyectos/* | sort -n | tail -n 1 | cut -f2 | xargs basename"; }
resolver_4() { en_srv "du -sh /srv/proyectos | cut -f1"; }
mutante_1() { echo 95; }
mutante_2() { en_srv "free -m | awk '/^Mem/ {print \$3}'"; }                               # used, no total
mutante_3() { if (( NIVEL >= 2 )); then echo "${CARP[2]}"; else echo "${CARP[1]}"; fi; }   # el archivo más grande (o el hueco), no la carpeta
mutante_4() {
    if (( NIVEL >= 2 )); then en_srv "du -s --apparent-size --block-size=1M /srv/proyectos | cut -f1"   # lo que "dice" pesar (con el hueco)
    else en_srv "du -s /srv/proyectos | cut -f1"; fi                                                     # en KB, sin -h ni -m
}

pista3_3() { echo "Del manual:"; echo; man_opcion du -s 3; man_opcion du -h 3; }

despues() {
    cat <<EOF
- df: ¿cuánto queda en cada disco? (Use%). du: ¿qué lo está llenando? Se usan juntos.
- free: la columna que importa es available. La RAM "libre" baja porque Linux la usa de cache.
- du -sh carpeta/* | sort -h ordena con unidades (K < M < G). Para el disco, du; para el tamaño
  "declarado" de un archivo, ls -l. Un archivo hueco dice mucho y ocupa poco.
- ls -l de una carpeta (4.0K) no es su contenido.
- En una alerta real de disco lleno: df -h para ver cuál, du -sh /* para bajar carpeta por carpeta.
Para explorar: man du → /--max-depth (du -h --max-depth=1 /var) · man df → /-i (inodos: un disco
puede "llenarse" de archivos chiquitos aunque tenga espacio).
Variante: $VARIANTE
EOF
}

preguntas() {
    cat <<'EOF'
¿Por qué ls -l dice 4.0K para una carpeta que tiene 50 MB adentro?
¿Por qué un servidor con poca memoria "free" puede estar perfectamente bien?
Si df dice 100 % y du -sh /* suma mucho menos, ¿qué podría estar pasando?
EOF
}
