# lib.sh — azar determinístico, ayudas de man y verificación. Viene de lab-linux-bidimension
# (motor/lib.sh), recortada a lo que usan los retos. Se carga con `source`.

# ── azar ────────────────────────────────────────────────────────────────────
# rnd N          → R en [0, N)
rnd() { R=$(( (RANDOM * 32768 + RANDOM) % $1 )); }
# rnd_entre A B  → R en [A, B]
rnd_entre() { R=$(( $1 + (RANDOM * 32768 + RANDOM) % ($2 - $1 + 1) )); }
# elegir a b c…  → E = uno de los argumentos
elegir() { E=${@:$(( RANDOM % $# + 1 )):1}; }
# barajar NOMBRE_ARRAY  → mezcla el array en el lugar (Fisher-Yates)
barajar() {
    local -n _bar=$1
    local i j t
    for (( i = ${#_bar[@]} - 1; i > 0; i-- )); do
        j=$(( RANDOM % (i + 1) ))
        t=${_bar[i]}; _bar[i]=${_bar[j]}; _bar[j]=$t
    done
}
# tomar ORIGEN N DESTINO → DESTINO = N elementos distintos de ORIGEN, al azar
tomar() {
    local -n _tor=$1 _tdst=$3
    local _tmp=("${_tor[@]}")
    barajar _tmp
    _tdst=("${_tmp[@]:0:$2}")
}

# ── escenario ───────────────────────────────────────────────────────────────
# rellenar ARCHIVO BYTES ETIQUETA → archivo de tamaño exacto; 1.ª línea "ID:ETIQUETA"
rellenar() {
    local cab="ID:$3"$'\n'
    local resto=$(( $2 - ${#cab} ))
    (( resto < 0 )) && resto=0
    { printf '%s' "$cab"; head -c "$resto" /dev/zero | tr '\0' 'x'; } > "$1"
}

# man_extracto PÁGINA REGEX_INICIO REGEX_FIN [MÁX_LÍNEAS] → imprime ese tramo de la página man
man_extracto() {
    local max=${4:-0}
    local txt
    txt=$(MANWIDTH=${MANWIDTH:-100} man -P cat "$1" 2>/dev/null) || txt=""
    if [ -z "$txt" ]; then
        echo "(no encontré 'man $1'; instalalo con: sudo apt install man-db manpages)"
        return
    fi
    # here-string y no pipe: awk sale antes de leer todo y un pipe daría SIGPIPE (rc=141)
    awk -v a="$2" -v b="$3" -v max="$max" '
        p && $0 ~ b {exit}
        $0 ~ a {p=1}
        p { print; if (max > 0 && ++n >= max) { print "              […]"; exit } }' <<< "$txt"
}

# man_opcion PÁGINA OPCIÓN [MÁX_LÍNEAS] → el párrafo de UNA opción (-d, --delete, -k…).
# Funciona con las páginas de GNU y con las de uutils (Ubuntu 26.04), que tienen otro formato.
# Si no está en man, cae a 'PÁGINA --help'.
man_opcion() {
    local pag=$1 op=$2 max=${3:-12} txt out
    txt=$(MANWIDTH=${MANWIDTH:-100} man -P cat "$pag" 2>/dev/null) || txt=""
    out=$(awk -v op="$op" -v max="$max" '
        function es_op(s,   k, sig) {
            k = index(s, op); if (k == 0) return 0
            if (k > 1 && substr(s, k - 2, 2) != ", " && substr(s, k - 1, 1) != "|" && substr(s, k - 1, 1) != "[") return 0
            sig = substr(s, k + length(op), 1)
            return (sig == "" || sig ~ /[ ,=\[|\]]/)
        }
        !p {
            linea = $0; sub(/^[ \t]+/, "", linea)
            if (linea ~ /^-/ && es_op(linea)) { p = 1; ind = match($0, /[^ \t]/); print; n = 1 }
            next
        }
        p {
            i = match($0, /[^ \t]/)
            if ($0 !~ /^[ \t]*$/ && i <= ind) exit
            print
            if (++n >= max) { print "              […]"; exit }
        }' <<< "$txt")
    if [ -z "$out" ]; then
        out=$("$pag" --help 2>&1 | grep -E -A2 -- "(^|[ ,])$op([ ,=]|$)" | head -n "$max")
    fi
    printf '%s\n' "${out:-(no encontré $op en man $pag)}"
    echo
}

# ── verificación ────────────────────────────────────────────────────────────
_PASS=0
_FAIL=0
ROGUE_DETALLE=${ROGUE_DETALLE:-0}   # 1 = mostrar nombres concretos (para depurar átomos)

inciso() { printf '── %s\n' "$*"; }
pass() { echo "[PASS] $1"; _PASS=$(( _PASS + 1 )); }
# fail "descripción" [esperado] [encontrado]
fail() {
    echo "[FAIL] $1"
    if [ $# -ge 2 ]; then
        echo "       esperado:   ${2:-<vacío>}"
        echo "       encontrado: ${3:-<vacío>}"
    fi
    _FAIL=$(( _FAIL + 1 ))
}
check_eq() { if [ "$2" = "$3" ]; then pass "$1"; else fail "$1" "$2" "$3"; fi; }
detalle() { [ "$ROGUE_DETALLE" = 1 ] && echo "       · $*"; return 0; }

# check_contenido "descripción" ARCHIVO "contenido esperado"
# Compara el archivo completo. Si difiere, muestra la primera línea distinta.
check_contenido() {
    local desc=$1 f=$2 esp=$3
    if [ ! -f "$f" ]; then
        fail "$desc" "existe el archivo $f" "no existe"
        return
    fi
    local enc
    enc=$(cat "$f"; printf x); enc=${enc%x}
    if [ "$enc" = "$esp" ]; then pass "$desc"; return; fi
    local -a le lf
    mapfile -t le <<< "${esp%$'\n'}"
    mapfile -t lf <<< "${enc%$'\n'}"
    [ -z "$enc" ] && lf=()
    local i n=${#le[@]}
    (( ${#lf[@]} > n )) && n=${#lf[@]}
    for (( i = 0; i < n; i++ )); do
        if [ "${le[i]-<no hay línea>}" != "${lf[i]-<no hay línea>}" ]; then
            fail "$desc" "${#le[@]} líneas; la línea $((i + 1)) es: ${le[i]-<no hay línea>}" \
                         "${#lf[@]} líneas; la línea $((i + 1)) es: ${lf[i]-<no hay línea>}"
            return
        fi
    done
    fail "$desc" "termina con salto de línea" "difiere en el salto de línea final"
}

# ── tareas (átomos con varias consignas por sala) ───────────────────────────
# tiene TAREA → ¿está en ${TAREAS[@]}?
tiene() { [[ " ${TAREAS[*]} " == *" $1 "* ]]; }
# ordenar_tareas t1 t2 … → deja TAREAS en ese orden de presentación
ordenar_tareas() {
    local -a _o=() ; local _t
    for _t in "$@"; do tiene "$_t" && _o+=("$_t"); done
    TAREAS=("${_o[@]}")
}

# _normalizar_lineas → quita \r, espacios al final, "./" inicial y líneas vacías; ordena sin repetir
_normalizar_lineas() { tr -d '\r' | sed -e 's/[[:space:]]*$//' -e 's#^\./##' | grep -v '^$' | LC_ALL=C sort -u; }

# check_conjunto "descripción" ARCHIVO "líneas esperadas" → mismo conjunto, sin importar el orden
check_conjunto() {
    if [ ! -f "$2" ]; then fail "$1" "existe el archivo $2" "no existe"; return; fi
    check_conjunto_txt "$1" "$(cat "$2")" "$3"
}
# check_conjunto_txt "descripción" "líneas encontradas" "líneas esperadas"
check_conjunto_txt() {
    local desc=$1 esp enc ne nf
    esp=$(printf '%s\n' "$3" | _normalizar_lineas)
    enc=$(printf '%s\n' "$2" | _normalizar_lineas)
    if [ "$esp" = "$enc" ]; then pass "$desc"; return; fi
    ne=$(printf '%s' "$esp" | grep -c ''); nf=$(printf '%s' "$enc" | grep -c '')
    local sobran faltan
    faltan=$(LC_ALL=C comm -23 <(printf '%s\n' "$esp") <(printf '%s\n' "$enc") | grep -c .)
    sobran=$(LC_ALL=C comm -13 <(printf '%s\n' "$esp") <(printf '%s\n' "$enc") | grep -c .)
    fail "$desc" "$ne líneas" "$nf líneas ($faltan faltan, $sobran sobran)"
}

# check_numero "descripción" ARCHIVO N → el archivo contiene solo ese número
check_numero() {
    if [ ! -f "$2" ]; then fail "$1" "existe el archivo $2" "no existe"; return; fi
    check_eq "$1" "$3" "$(tr -d ' \t\r\n' < "$2")"
}

# lista_corta a b c … → "a, b, c, …" (máximo 4)
lista_corta() {
    local out="" i=0
    for x in "$@"; do
        (( i == 4 )) && { out+=", …"; break; }
        out+="${out:+, }$x"; i=$(( i + 1 ))
    done
    printf '%s' "${out:-<ninguno>}"
}

# ── atajos para el Aula (también sirven en los átomos) ─────────────────────
# check_existe "descripción" RUTA [f|d|l] → existe (y es archivo, carpeta o enlace simbólico)
check_existe() {
    local desc=$1 r=$2 t=${3:-}
    case $t in
        f) [ -f "$r" ] && [ ! -L "$r" ] && { pass "$desc"; return; }; fail "$desc" "un archivo: $r" "$(_que_es "$r")" ;;
        d) [ -d "$r" ] && [ ! -L "$r" ] && { pass "$desc"; return; }; fail "$desc" "una carpeta: $r" "$(_que_es "$r")" ;;
        l) [ -L "$r" ] && { pass "$desc"; return; }; fail "$desc" "un enlace simbólico: $r" "$(_que_es "$r")" ;;
        *) { [ -e "$r" ] || [ -L "$r" ]; } && { pass "$desc"; return; }; fail "$desc" "existe $r" "no existe" ;;
    esac
}
# check_falta "descripción" RUTA → NO existe
check_falta() {
    if [ -e "$2" ] || [ -L "$2" ]; then fail "$1" "que $2 no exista" "existe ($(_que_es "$2"))"; else pass "$1"; fi
}
_que_es() {
    if [ -L "$1" ]; then echo "un enlace simbólico"
    elif [ -d "$1" ]; then echo "una carpeta"
    elif [ -f "$1" ]; then echo "un archivo"
    elif [ -e "$1" ]; then echo "otra cosa"
    else echo "no existe"
    fi
}


# ── el servidor (LXD) ───────────────────────────────────────────────────────
# Los retos trabajan sobre el contenedor $CT (srv; las pruebas usan srv-qa). Todo como root,
# desde la VM: el operador entra por SSH con la cuenta alumno.
# lxcn … → lxc sin stdin: algunos subcomandos (snapshot, launch) leen stdin si no es una terminal
#   y por SSH, sin terminal, se quedan esperando para siempre
lxcn() { command lxc "$@" </dev/null; }
# en_srv 'CÓDIGO' → corre el código adentro del servidor, como root (sin stdin)
en_srv() { lxc exec "$CT" -- bash -c "$*" </dev/null; }
# en_srv_como USUARIO 'CÓDIGO' → como ese usuario, con su entorno de login
en_srv_como() { local u=$1; shift; lxc exec "$CT" -- su - "$u" -c "$*" </dev/null; }
# srv_archivo RUTA [DUEÑO] [MODO] < CONTENIDO → escribe un archivo en el servidor (crea la carpeta)
srv_archivo() {
    local r=$1 o=${2:-root:root} m=${3:-644}
    lxc exec "$CT" -- bash -c "install -d \"\$(dirname '$r')\" && cat > '$r' && chown $o '$r' && chmod $m '$r'"
}
# srv_nombre NOMBRE → el hostname del servidor (y /etc/hosts, para que sudo no se queje)
srv_nombre() {
    en_srv "hostname '$1'; echo '$1' > /etc/hostname
            sed -i '/^127\.0\.1\.1[[:space:]]/d' /etc/hosts; echo '127.0.1.1 $1' >> /etc/hosts"
}

# ── respuestas (objetivos de tipo pregunta) ─────────────────────────────────
# El motor pone en RESP lo que el operador respondió con: server responder N …
# _norm_resp TEXTO → minúsculas, sin comillas ni espacios en los bordes, espacios internos simples
_norm_resp() {
    printf '%s' "$1" | tr -d '\r' | tr '[:upper:]' '[:lower:]' \
        | sed -e "s/^[[:space:]\"'\`]*//" -e "s/[[:space:]\"'\`.]*\$//" -e 's/[[:space:]]\+/ /g'
}
# resp_eq "descripción" ESPERADO [OTRA…] → la respuesta coincide con alguna (sin mayúsculas)
resp_eq() {
    local desc=$1 r e; shift
    r=$(_norm_resp "${RESP:-}")
    [ -n "$r" ] || { fail "$desc" "una respuesta" "sin responder"; return; }
    for e in "$@"; do [ "$r" = "$(_norm_resp "$e")" ] && { pass "$desc"; return; }; done
    fail "$desc" "otra respuesta" "${RESP:-}"
}
# _num TEXTO → el primer número del texto (acepta coma decimal): "5,2 GiB" → 5.2
_num() { printf '%s' "$1" | tr ',' '.' | grep -oE '[0-9]+(\.[0-9]+)?' | head -n 1; }
# resp_num "descripción" ESPERADO TOLERANCIA → número dentro de ±TOLERANCIA (misma unidad)
resp_num() {
    local desc=$1 esp=$2 tol=$3 n
    n=$(_num "${RESP:-}")
    [ -n "$n" ] || { fail "$desc" "un número" "${RESP:-sin responder}"; return; }
    if awk -v n="$n" -v e="$esp" -v t="$tol" 'BEGIN { d = n - e; if (d < 0) d = -d; exit !(d <= t) }'; then
        pass "$desc"
    else
        fail "$desc" "otro número" "$RESP"
    fi
}
# _palabras TEXTO → las palabras, una por línea, sin repetir y ordenadas (separadas por espacios o comas)
_palabras() { _norm_resp "$1" | tr ',;' '  ' | tr -s ' ' '\n' | sed '/^$/d' | LC_ALL=C sort -u; }
# resp_conjunto "descripción" "a b c" → las mismas palabras, en cualquier orden (con espacios o comas)
resp_conjunto() {
    local desc=$1 r e
    r=$(_palabras "${RESP:-}"); e=$(_palabras "$2")
    [ -n "$r" ] || { fail "$desc" "una respuesta" "sin responder"; return; }
    if [ "$r" = "$e" ]; then pass "$desc"; return; fi
    fail "$desc" "$(grep -c . <<< "$e") elemento(s)" "$(grep -c . <<< "$r"): ${RESP:-}"
}
