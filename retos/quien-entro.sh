# Reto de lab-server · módulo 1: ¿quién anduvo por acá? Leer el registro de ingresos del servidor
# (/var/log/auth.log): quién entró, desde dónde, y quién intentó entrar sin poder. grep, cut/awk,
# sort, uniq aplicados a un log de seguridad real. Spoiler: contiene la solución.

RETO_ID=quien-entro
RETO_TITULO="¿Quién anduvo por acá? El registro de ingresos"
RETO_MODULO=1
RETO_MINUTOS=20
RETO_NUEVO="/var/log/auth.log zgrep"
RETO_REQUIERE=""

_GENTE=(marta julian sofia nicolas laura ramiro carla)
_ATACANTES=(45.13.22.9 103.77.4.150 185.220.101.33 61.177.172.60 92.118.39.71)
_INVALIDOS=(admin test oracle pi usuario ftp)

# _ev DÍA HH MM SS "MENSAJE" → suma una línea de auth.log al evento (el orden lo da la hora)
_ev() {
    rnd_entre 1000 9999; local pid=$R
    rnd_entre 100000 999999
    EV+=("$(printf '2026-12-%02d %02d:%02d:%02d|2026-12-%02dT%02d:%02d:%02d.%06d-03:00 %s sshd-session[%d]: %s' \
        "$1" "$2" "$3" "$4" "$1" "$2" "$3" "$4" "$R" "$HOST" "$pid" "$5")")
}
_puerto() { rnd_entre 32768 60999; P=$R; }

plan() {
    elegir telar-web01 telar-app telar-datos; HOST=$E
    EV=()
    local -a g; tomar _GENTE 4 g
    rnd_entre 3 4; local n=$R
    GENTE=("${g[@]:0:n}")
    OBJ_P=${GENTE[0]}
    local p i k ip d h m s
    # cada persona entra 2 a 4 veces desde la oficina; OBJ_P, la última vez desde su casa
    for (( i = 0; i < n; i++ )); do
        p=${GENTE[i]}; ip="192.168.10.$(( 20 + i * 7 ))"
        rnd_entre 2 4; local veces=$R
        for (( k = 0; k < veces; k++ )); do
            d=$(( 12 + k % 2 )); rnd_entre 8 17; h=$R; rnd 60; m=$R; rnd 60; s=$R
            (( i == 0 )) && { d=12; h=$(( 8 + k )); }
            _puerto; _ev $d $h $m $s "Accepted password for $p from $ip port $P ssh2"
        done
    done
    rnd_entre 1 250; ULT_IP="181.47.$(( 10 + R % 200 )).$R"
    _puerto; _ev 13 21 47 12 "Accepted password for $OBJ_P from $ULT_IP port $P ssh2"
    # los ataques: A1 hace más intentos (root y cuentas que no existen) que A2
    local -a a; tomar _ATACANTES 2 a
    TOP_IP=${a[0]}; OTRA_IP=${a[1]}
    rnd_entre 6 9; local r1=$R; rnd_entre 2 4; local r2=$R
    rnd_entre 4 6; local inv1=$R
    ROOT_FAILS=$(( r1 + r2 )); FAILS_SIN_ROOT=0
    for (( k = 0; k < r1; k++ )); do _puerto; _ev 13 3 $(( 10 + k )) $(( k * 7 % 60 )) "Failed password for root from $TOP_IP port $P ssh2"; done
    for (( k = 0; k < inv1; k++ )); do
        elegir "${_INVALIDOS[@]}"; _puerto
        _ev 13 3 $(( 30 + k )) 5 "Invalid user $E from $TOP_IP port $P"
        _ev 13 3 $(( 30 + k )) 7 "Failed password for invalid user $E from $TOP_IP port $P ssh2"
    done
    for (( k = 0; k < r2; k++ )); do _puerto; _ev 12 2 $(( 5 + k )) 30 "Failed password for root from $OTRA_IP port $P ssh2"; done
    if (( NIVEL >= 1 )); then
        # alguien de la casa se equivoca de contraseña antes de entrar (no es un ataque, pero es un fallo)
        p=${GENTE[1]}
        _puerto; _ev 13 9 14 2 "Failed password for $p from 192.168.10.27 port $P ssh2"
        _puerto; _ev 13 9 14 40 "Accepted password for $p from 192.168.10.27 port $P ssh2"
    fi
    mapfile -t EV < <(printf '%s\n' "${EV[@]}" | sort)
    # nivel 2: lo del día 12 quedó en el archivo anterior (la rotación de logs)
    if (( NIVEL >= 2 )); then CORTE="2026-12-13"; else CORTE="2026-12-01"; fi

    local archivos="/var/log/auth.log"; (( NIVEL >= 2 )) && archivos="/var/log/auth.log y /var/log/auth.log.1 (el de antes de la rotación)"
    OBJ_TXT[1]="Según $archivos: ¿cuántas cuentas distintas entraron por SSH, sin contarte a vos?"
    OBJ_TIPO[1]=pregunta
    OBJ_TXT[2]="¿Desde qué IP entró $OBJ_P la ÚLTIMA vez?"
    OBJ_TIPO[2]=pregunta
    OBJ_TXT[3]="¿Cuántos intentos fallidos de contraseña hubo contra la cuenta root?"
    OBJ_TIPO[3]=pregunta
    OBJ_TXT[4]="¿Qué IP hizo más intentos fallidos (contra cualquier cuenta)?"
    OBJ_TIPO[4]=pregunta

    PISTA1[1]="Los ingresos buenos dicen 'Accepted'. ¿Qué parte de esa línea es la cuenta?"
    PISTA2[1]="grep Accepted /var/log/auth.log, quedate con la palabra después de 'for' (awk o cut) y contá las distintas (sort -u, wc -l). Guía, partes 2 y 3."
    PISTA1[2]="Si filtrás los ingresos de $OBJ_P, ¿en qué orden salen? ¿Cuál es la última línea?"
    PISTA2[2]="grep \"Accepted.* for $OBJ_P \" … | tail -n 1, y mirá la IP después de 'from'."
    PISTA1[3]="Los fallos dicen 'Failed password'. ¿Todas las líneas que dicen root son contra la cuenta root?"
    PISTA2[3]="grep 'Failed password for root ' … | wc -l  (el espacio después de root importa)"
    PISTA1[4]="Primero quedate con las IP de los fallos, después contá cuántas veces aparece cada una."
    PISTA2[4]="grep 'Failed password' … | grep -oE 'from [0-9.]+' | sort | uniq -c | sort -rn"
    local f="/var/log/auth.log"; (( NIVEL >= 2 )) && f="/var/log/auth.log /var/log/auth.log.1"
    SOL[1]="  grep Accepted $f | awk '{print \$9}' | grep -v $CUENTA | sort -u | wc -l     → ${#GENTE[@]}
      # \$9 es la palabra después de 'for' (en: Accepted password for marta from …)"
    SOL[2]="  grep -h \"Accepted.* for $OBJ_P \" $f | sort | tail -n 1      → $ULT_IP"
    SOL[3]="  grep -h 'Failed password for root ' $f | wc -l      → $ROOT_FAILS
      # 'invalid user …' son cuentas que NO existen: no cuentan como root"
    SOL[4]="  grep -h 'Failed password' $f | grep -oE 'from [0-9.]+' | sort | uniq -c | sort -rn | head -n 1   → $TOP_IP"
    VARIANTE="$HOST · ${#GENTE[@]} cuentas (${GENTE[*]}) · $OBJ_P último desde $ULT_IP · root $ROOT_FAILS fallos · top $TOP_IP"
}

preparar() {
    srv_nombre "$HOST"
    local p
    for p in "${GENTE[@]}"; do en_srv "id $p >/dev/null 2>&1 || useradd -m -s /bin/bash $p"; done
    local viejo="" nuevo="" e
    for e in "${EV[@]}"; do
        if [[ ${e%%|*} < $CORTE ]]; then viejo+="${e#*|}"$'\n'; else nuevo+="${e#*|}"$'\n'; fi
    done
    [ -n "$viejo" ] && printf '%s' "$viejo" | srv_archivo /var/log/auth.log.1 syslog:adm 640
    # lo nuevo va ANTES de lo que el servidor ya registró hoy (sus arranques y tu ingreso)
    printf '%s' "$nuevo" | lxc exec "$CT" -- bash -c 'cat - /var/log/auth.log > /tmp/auth.nuevo && cat /tmp/auth.nuevo > /var/log/auth.log && rm /tmp/auth.nuevo'
}

historia() {
    cat <<EOF
Marta: "Seguridad me pidió un resumen de quién entra a $HOST. No hace falta nada sofisticado: el
servidor anota cada ingreso, bueno o malo, en un log. Quiero saber quiénes entraron, desde dónde
entró $OBJ_P la última vez (no me suena esa conexión), y cuánto nos están atacando la cuenta root."
EOF
}

GUIA_TIT[1]="El registro de ingresos: /var/log/auth.log"
guia_1() {
    cat <<'EOF'
Cada vez que alguien entra (o intenta entrar) por SSH, el servidor lo anota en /var/log/auth.log.
Para leerlo tenés que estar en el grupo adm (vos estás: lo viste en "quién soy").

   less /var/log/auth.log            para recorrerlo (q para salir, / para buscar)
   tail -n 20 /var/log/auth.log      las últimas 20 líneas

Las líneas que importan hoy:

   2026-12-13T09:14:40.123456-03:00 telar-web01 sshd-session[4211]: Accepted password for marta from 192.168.10.27 port 51234 ssh2
   └ cuándo                          └ máquina   └ el programa       └ ENTRÓ marta, desde esa IP

   … Failed password for root from 45.13.22.9 port 40112 ssh2
       └ alguien probó una contraseña para root, y falló

   … Invalid user admin from 45.13.22.9 port 40113
   … Failed password for invalid user admin from 45.13.22.9 port 40113 ssh2
       └ probó una cuenta que NI EXISTE (típico de los robots que barren internet)

Tus propios ingresos también están: vas a ver "Accepted … for alumno".
EOF
}

GUIA_TIT[2]="Quedarte con una parte de la línea: awk '{print $N}'"
guia_2() {
    cat <<'EOF'
Ya sabés filtrar líneas con grep. Para quedarte con UNA palabra de cada línea, awk la numera:

   … sshd-session[4211]: Accepted password for marta from 192.168.10.27 port 51234 ssh2
   $1                    $2  $3  ...  (cada palabra separada por espacios es un $N)

   grep Accepted /var/log/auth.log | awk '{print $9}'

Contá las palabras de una línea de ejemplo para saber qué número buscás. cut -d' ' -fN hace lo
mismo (lo viste en el Aula). Y para una parte que tiene forma conocida, grep -o con una regex:

   grep -oE 'from [0-9.]+'      → "from 192.168.10.27"
EOF
}

GUIA_TIT[3]="Contar: sort, uniq y wc"
guia_3() {
    cat <<'EOF'
Lo del Aula, aplicado a un log de seguridad:

   … | sort -u | wc -l                   cuántos DISTINTOS hay
   … | sort | uniq -c | sort -rn         cuántas veces aparece cada uno, el que más arriba
   … | tail -n 1                         el último (el log ya está en orden de tiempo)

Ojo con lo que parece igual y no es:
   'Failed password for root '  (con el espacio)  ≠  'for invalid user root…'
Antes de contar, mirá las líneas que te quedaron: grep … | head.

Y cuando el log rota (auth.log.1, auth.log.2.gz…), lo de días anteriores está en esos archivos.
grep acepta varios: grep -h PATRÓN auth.log auth.log.1 (-h: sin el nombre del archivo adelante).
Los .gz se leen con zgrep, igual que grep.
EOF
}

verificar_1() { resp_num "las cuentas que entraron" "${#GENTE[@]}" 0; }
verificar_2() { resp_eq "la última IP de $OBJ_P" "$ULT_IP"; }
verificar_3() { resp_num "los fallos contra root" "$ROOT_FAILS" 0; }
verificar_4() { resp_eq "la IP con más fallos" "$TOP_IP"; }

resolver_1() { echo "${#GENTE[@]}"; }
resolver_2() { en_srv "grep -h 'Accepted.* for $OBJ_P ' /var/log/auth.log.1 /var/log/auth.log 2>/dev/null | sort | tail -n 1 | grep -oE 'from [0-9.]+' | cut -d' ' -f2"; }
resolver_3() { en_srv "cat /var/log/auth.log.1 /var/log/auth.log 2>/dev/null | grep -c 'Failed password for root '"; }
resolver_4() { en_srv "cat /var/log/auth.log.1 /var/log/auth.log 2>/dev/null | grep 'Failed password' | grep -oE 'from [0-9.]+' | sort | uniq -c | sort -rn | head -n 1 | grep -oE '[0-9.]+\$'"; }
mutante_1() { en_srv "grep -c Accepted /var/log/auth.log"; }                       # las líneas, no las cuentas
mutante_2() { echo "192.168.10.20"; }                                                  # la de la oficina
mutante_3() { en_srv "cat /var/log/auth.log 2>/dev/null | grep -c 'root'"; }           # cualquier línea con root (y sin el .1)
mutante_4() { echo "$OTRA_IP"; }

pista3_3() { echo "Del manual:"; echo; man_opcion grep -c 3; man_opcion grep -h 3; }

despues() {
    cat <<EOF
- /var/log/auth.log es el registro de ingresos: Accepted (entró), Failed password (falló),
  Invalid user (probaron una cuenta que no existe). Se lee con el grupo adm (o sudo).
- grep para filtrar, awk '{print \$N}' o grep -o para quedarte con una parte, sort | uniq -c para contar.
- Los logs rotan: lo viejo pasa a auth.log.1, .2.gz… Una pregunta "de la semana" mira todos (zgrep para los .gz).
- Lo que viste es lo de todos los servidores con SSH abierto a internet: robots probando root y
  cuentas típicas. Por eso se prohíbe entrar como root por SSH y se usan llaves (módulo 7).
Para explorar: man journalctl → /_COMM (journalctl _COMM=sshd-session: lo mismo, desde el journal).
Variante: $VARIANTE
EOF
}

preguntas() {
    cat <<'EOF'
¿Por qué 'Failed password for invalid user root' no es lo mismo que 'Failed password for root'?
Una cuenta con 3 fallos seguidos de un Accepted, desde la IP de la oficina: ¿ataque o error de tipeo? ¿Qué mirarías?
¿Por qué contar líneas con Accepted no te dice cuántas personas entraron?
EOF
}
