# Reto de lab-server · módulo 2: antes de tocar, respaldo. Empaquetar la configuración de una
# aplicación con tar (sin la basura .tmp desde el nivel 1, con un archivo que solo lee root en el
# nivel 2: el primer sudo), contar lo que quedó adentro y dejar la huella sha256 para verificarlo.
# Spoiler: contiene la solución.

RETO_ID=respaldo-antes
RETO_TITULO="Antes de tocar, respaldo: tar y su huella"
RETO_MODULO=2
RETO_MINUTOS=20
RETO_NUEVO="tar -czf (en el servidor) sha256sum -c sudo"
RETO_REQUIERE=""

_APPS=(pedidos stock turnos socios)

plan() {
    elegir telar-app telar-web01; HOST=$E
    elegir "${_APPS[@]}"; APP=$E
    rnd_entre 1 28; FECHA=$(printf '2026-12-%02d' "$R")
    ARCHIVO="$APP-$FECHA.tar.gz"
    DESTINO="/home/$CUENTA/respaldos/$ARCHIVO"
    # los archivos de /etc/APP (ruta relativa); .tmp desde el nivel 1; secretos.conf (solo root) en el nivel 2
    BUENOS=("$APP.conf" "usuarios.list" "conf.d/10-red.conf" "conf.d/20-correo.conf")
    rnd 2; (( R )) && BUENOS+=("conf.d/30-reportes.conf")
    (( NIVEL >= 2 )) && BUENOS+=("secretos.conf")
    TMPS=(); (( NIVEL >= 1 )) && TMPS=("cache.tmp" "conf.d/.editando.tmp")
    N_ARCH=${#BUENOS[@]}

    OBJ_TXT[1]="Antes de que Marta toque la configuración de $APP, respaldá la carpeta /etc/$APP entera en ~/respaldos/$ARCHIVO (un tar comprimido con gzip).$( (( NIVEL >= 1 )) && echo " Sin los archivos .tmp: son basura del editor.")"
    OBJ_TIPO[1]=tarea
    OBJ_TXT[2]="¿Cuántos archivos (sin contar carpetas) quedaron adentro del respaldo?"
    OBJ_TIPO[2]=pregunta
    OBJ_TXT[3]="Dejá al lado la huella del respaldo, ~/respaldos/$ARCHIVO.sha256, de forma que sha256sum -c la verifique."
    OBJ_TIPO[3]=tarea

    PISTA1[1]="Es el tar del Aula: c (crear), z (gzip), f (el archivo). ¿Existe la carpeta ~/respaldos?$( (( NIVEL >= 1 )) && echo " tar tiene una opción para dejar afuera lo que coincide con un patrón.")$( (( NIVEL >= 2 )) && echo " Y si tar dice 'Permission denied', leé bien QUÉ archivo no pudo leer.")"
    PISTA2[1]="mkdir -p ~/respaldos; tar -czf ~/respaldos/$ARCHIVO /etc/$APP$( (( NIVEL >= 1 )) && echo "   · --exclude='*.tmp' (va antes de la carpeta)")$( (( NIVEL >= 2 )) && echo "   · secretos.conf solo lo lee root: sudo tar …")"
    PISTA1[2]="tar puede LISTAR lo que tiene un archivo sin extraerlo. ¿Cómo distinguís las carpetas en esa lista?"
    PISTA2[2]="tar -tzf ~/respaldos/$ARCHIVO   → las carpetas terminan en /. grep -v '/\$' | wc -l"
    PISTA1[3]="sha256sum escribe la huella con el nombre del archivo. Para que -c la encuentre, ¿desde qué carpeta conviene generarla?"
    PISTA2[3]="cd ~/respaldos; sha256sum $ARCHIVO > $ARCHIVO.sha256; sha256sum -c $ARCHIVO.sha256"
    SOL[1]="  mkdir -p ~/respaldos
  $( (( NIVEL >= 2 )) && echo "sudo ")tar -czf ~/respaldos/$ARCHIVO $( (( NIVEL >= 1 )) && echo "--exclude='*.tmp' ")/etc/$APP$( (( NIVEL >= 2 )) && printf '\n      # secretos.conf es 600 de root: sin sudo, tar lo saltea con un error y el respaldo queda incompleto')
      # tar avisa 'Removing leading /': guarda etc/$APP/… (relativo), y está bien así"
    SOL[2]="  tar -tzf ~/respaldos/$ARCHIVO | grep -v '/\$' | wc -l      → $N_ARCH"
    SOL[3]="  cd ~/respaldos && sha256sum $ARCHIVO > $ARCHIVO.sha256
  sha256sum -c $ARCHIVO.sha256       → $ARCHIVO: OK
      # si la generás con la ruta completa (/home/…), -c la busca en esa ruta: también anda, pero
      # se rompe si movés la carpeta. Con el nombre solo, viaja con el respaldo."
    VARIANTE="$HOST · /etc/$APP → $ARCHIVO · $N_ARCH archivos$( (( NIVEL >= 1 )) && echo " + .tmp")$( (( NIVEL >= 2 )) && echo " + secretos.conf (root)")"
}

preparar() {
    srv_nombre "$HOST"
    local f
    for f in "${BUENOS[@]}" "${TMPS[@]}"; do
        printf '# %s de %s (Cooperativa El Telar)\nclave = valor-%s\n' "$f" "$APP" "${f//[^a-z]/}" | srv_archivo "/etc/$APP/$f"
    done
    (( NIVEL >= 2 )) && en_srv "chmod 600 /etc/$APP/secretos.conf"
    return 0
}

historia() {
    cat <<EOF
Marta: "Mañana cambio la configuración de $APP en $HOST. Regla de la casa: nadie toca /etc sin un
respaldo al lado. Haceme el tar de /etc/$APP en tu carpeta, con la fecha del cambio ($FECHA) en el
nombre, y dejale la huella, así si mañana algo sale mal sabemos que el respaldo está sano."
EOF
}

GUIA_TIT[1]="Respaldar con tar, en el servidor"
guia_1() {
    cat <<'EOF'
Es el tar del Aula, ahora con una carpeta de verdad:

   mkdir -p ~/respaldos
   tar -czf ~/respaldos/pedidos-2026-12-05.tar.gz /etc/pedidos
        │││  └ el archivo que se crea                └ lo que se guarda
        ││└ f: el archivo va a continuación
        │└ z: comprimir con gzip
        └ c: crear

   tar: Removing leading `/' from member names

Ese aviso es normal: guarda etc/pedidos/… sin la / del principio, para que al extraer no pise el
/etc de la máquina donde lo abras.

Dejar cosas afuera:   tar -czf … --exclude='*.tmp' /etc/pedidos
(las comillas para que bash no expanda el * antes de tiempo).

Listar sin extraer:   tar -tzf respaldo.tar.gz      (t: listar) · las carpetas terminan en /
EOF
}

GUIA_TIT[2]="La huella: sha256sum y sha256sum -c"
guia_2() {
    cat <<'EOF'
Un respaldo que no se puede verificar es una esperanza. La huella dice "este archivo es este":

   cd ~/respaldos
   sha256sum pedidos-2026-12-05.tar.gz > pedidos-2026-12-05.tar.gz.sha256

   sha256sum -c pedidos-2026-12-05.tar.gz.sha256
   pedidos-2026-12-05.tar.gz: OK

El .sha256 tiene la huella Y el nombre del archivo. -c recalcula y compara. Generala desde la
carpeta del respaldo, con el nombre solo: así sirve aunque muevas la carpeta entera.
EOF
}

GUIA_TIT[3]="Cuando algo es solo de root: sudo"
guia_3() {
    cat <<'EOF'
Algunos archivos de /etc solo los puede leer root (por ejemplo, los que tienen contraseñas):

   -rw------- 1 root root  … secretos.conf          ← solo root lee y escribe

Si tar no puede leer un archivo, avisa (Permission denied) y SIGUE: el respaldo queda incompleto
y tar termina con error. Leé siempre lo que dice tar.

sudo corre UN comando como root:

   sudo tar -czf ~/respaldos/… /etc/pedidos

Te pide TU contraseña (la de alumno, no la de root) y la recuerda unos minutos. Solo funciona porque
estás en el grupo sudo. El archivo que se crea queda a nombre de root; para leerlo o verificarlo
alcanza con tus permisos (es legible para todos).

En el módulo 3 vas a ver sudo con más cuidado. Por ahora, la regla: sudo solo para el comando que
lo necesita, no "por las dudas".
EOF
}

# _tar_ok → verifica el respaldo adentro del servidor; imprime "ok" o el problema
_tar_ok() {
    en_srv "
        f=$DESTINO
        [ -f \$f ] || { echo 'no existe'; exit; }
        gzip -t \$f 2>/dev/null || { echo 'no es un .tar.gz válido'; exit; }
        t=\$(mktemp -d); tar -xzf \$f -C \$t 2>/dev/null || { echo 'tar no lo puede extraer'; rm -rf \$t; exit; }
        base=\$(find \$t -type d -path '*/$APP' | head -n 1)
        [ -n \"\$base\" ] || { echo 'adentro no está la carpeta $APP'; rm -rf \$t; exit; }
        falta=0; for r in ${BUENOS[*]}; do cmp -s /etc/$APP/\$r \$base/\$r || falta=\$((falta+1)); done
        sobran=\$(find \$t -type f -name '*.tmp' | wc -l)
        n=\$(find \$t -type f | wc -l)
        rm -rf \$t
        if [ \$falta -gt 0 ]; then echo \"faltan \$falta archivo(s) o no son iguales\"
        elif [ \$sobran -gt 0 ]; then echo \"tiene \$sobran archivo(s) .tmp\"
        elif [ \$n -ne ${#BUENOS[@]} ]; then echo \"tiene \$n archivos\"
        else echo ok; fi"
}
verificar_1() {
    local r; r=$(_tar_ok)
    if [ "$r" = ok ]; then pass "~/respaldos/$ARCHIVO tiene /etc/$APP completo"
    else fail "~/respaldos/$ARCHIVO tiene /etc/$APP completo" "los $N_ARCH archivos de /etc/$APP, iguales" "$r"; fi
}
verificar_2() { resp_num "los archivos del respaldo" "$N_ARCH" 0; }
verificar_3() {
    local f=$DESTINO.sha256
    if ! en_srv "test -f $f"; then fail "la huella $ARCHIVO.sha256" "el archivo al lado del respaldo" "no está"; return; fi
    if en_srv "cd /home/$CUENTA/respaldos && sha256sum -c --status $ARCHIVO.sha256 2>/dev/null && grep -q '$ARCHIVO' $ARCHIVO.sha256"; then
        pass "sha256sum -c verifica el respaldo"
    else fail "sha256sum -c verifica el respaldo" "OK" "FAILED o no lo encuentra"; fi
}

_hacer_tar() {   # [sin_exclude]
    local ex="--exclude='*.tmp'"; [ "${1:-}" = sin ] && ex=""
    en_srv "install -d -o $CUENTA -g $CUENTA /home/$CUENTA/respaldos; tar -czf $DESTINO $ex /etc/$APP 2>/dev/null"
}
resolver_1() { _hacer_tar; }
resolver_2() { echo "$N_ARCH"; }
resolver_3() { en_srv_como "$CUENTA" "cd ~/respaldos && sha256sum $ARCHIVO > $ARCHIVO.sha256"; }
mutante_1() {
    if (( NIVEL >= 2 )); then en_srv_como "$CUENTA" "mkdir -p ~/respaldos; tar -czf ~/respaldos/$ARCHIVO --exclude='*.tmp' /etc/$APP 2>/dev/null"   # sin sudo: falta secretos
    elif (( NIVEL == 1 )); then _hacer_tar sin                                                                                                   # con los .tmp
    else en_srv_como "$CUENTA" "mkdir -p ~/respaldos; tar -cf ~/respaldos/$ARCHIVO /etc/$APP/$APP.conf 2>/dev/null"; fi                        # un solo archivo, sin z
}
mutante_2() { echo $(( N_ARCH + 2 )); }                       # contó también las carpetas
mutante_3() { _hacer_tar; en_srv_como "$CUENTA" "cd ~/respaldos && sha256sum /etc/hostname | sed 's#/etc/hostname#$ARCHIVO#' > $ARCHIVO.sha256"; }   # la huella de otro archivo

pista3_1() { echo "Del manual:"; echo; man_opcion tar --exclude 4; man_opcion tar -z 3; }
pista3_3() { echo "Del manual:"; echo; man_opcion sha256sum -c 3; }

despues() {
    cat <<EOF
- Antes de tocar /etc: tar -czf ~/respaldos/APP-FECHA.tar.gz /etc/APP, y la huella al lado.
- tar -tzf lista sin extraer; las carpetas terminan en /.
- --exclude='*.tmp' deja afuera la basura (con comillas).
- tar que no puede leer un archivo AVISA y sigue: el respaldo queda incompleto. Leé lo que dice.
- sudo para el comando que lo necesita, no para todos. Te pide tu contraseña, no la de root.
- La huella con el nombre solo (desde la carpeta) viaja con el respaldo.
Para explorar: man tar → /--listed-incremental (respaldos incrementales) · /-p (conservar permisos al extraer).
Variante: $VARIANTE
EOF
}

preguntas() {
    cat <<'EOF'
¿Por qué tar quita la / del principio de las rutas? ¿Qué pasaría al extraer si no lo hiciera?
Si tar dice "Permission denied" en un archivo, ¿el respaldo sirve? ¿Cómo te das cuenta después?
¿Para qué sirve la huella si el respaldo ya está en tu carpeta?
EOF
}
