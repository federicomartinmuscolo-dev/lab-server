# Reto de lab-server · módulo 1: el mapa del servidor. Dónde vive cada parte de una aplicación
# (/opt, /etc, /var/log, /var/lib, /srv), encontrar un dato con grep -r en la configuración, la
# convención conf.d (lo de adentro pisa al principal), el log más reciente con ls -lt, y copiar una
# configuración para leerla tranquilo. Spoiler: contiene la solución.

RETO_ID=mapa-del-servidor
RETO_TITULO="El mapa: dónde vive cada parte de una aplicación"
RETO_MODULO=1
RETO_MINUTOS=20
RETO_NUEVO="grep -r ls -lt /opt /var/lib conf.d"
RETO_REQUIERE=""

_APPS=(pedidos stock turnos socios)
_LOGS=(api.log importador.log tareas.log correo.log accesos.log)

plan() {
    elegir telar-app telar-web01 telar-intranet; HOST=$E
    elegir "${_APPS[@]}"; APP=$E
    rnd_entre 8000 8999; PUERTO=$R
    if (( NIVEL >= 1 )); then rnd_entre 9000 9499; PUERTO_LOCAL=$R; else PUERTO_LOCAL=""; fi
    PUERTO_OK=${PUERTO_LOCAL:-$PUERTO}
    if (( NIVEL == 0 )); then DATOS=/var/lib/$APP; else DATOS=/srv/$APP/datos; fi
    local -a l; tomar _LOGS 4 l
    mapfile -t l < <(printf "%s\n" "${l[@]}" | LC_ALL=C sort)   # en orden alfabético: el más reciente es uno del medio
    rnd 2; NUEVO=${l[1 + R]}                  # ni el primero ni el último del abecedario
    LOGS=("${l[@]}")
    OBJ_TXT[1]="La aplicación $APP atiende en un puerto que está en su configuración. ¿Cuál es?"
    OBJ_TIPO[1]=pregunta
    OBJ_TXT[2]="¿Cuál es el archivo de log de $APP que se modificó más recientemente? (el nombre)"
    OBJ_TIPO[2]=pregunta
    OBJ_TXT[3]="¿En qué carpeta guarda $APP sus datos? (la ruta completa)"
    OBJ_TIPO[3]=pregunta
    OBJ_TXT[4]="Copiá el archivo de configuración principal de $APP a tu carpeta personal, con el nombre $APP.conf.copia."
    OBJ_TIPO[4]=tarea

    PISTA1[1]="¿En qué carpeta vive la configuración de casi todo en Linux? Buscá ahí la palabra 'puerto'."
    PISTA2[1]="grep -r puerto /etc/$APP  (-r: en todos los archivos de la carpeta y sus subcarpetas).$( (( NIVEL >= 1 )) && echo " Si aparece más de una vez, leé los comentarios del archivo principal: ¿cuál manda?")"
    PISTA1[2]="Los logs viven en /var/log. ¿Cómo se ordena un listado por fecha de modificación?"
    PISTA2[2]="ls -lt /var/log/$APP   (-t: por tiempo, el más nuevo arriba)"
    PISTA1[3]="¿La configuración dirá dónde están los datos? Buscá una palabra como 'datos'."
    PISTA2[3]="grep -r datos /etc/$APP"
    PISTA1[4]="Es un cp como cualquier otro: ¿cuál es el ORIGEN (la ruta completa) y cuál el destino?"
    PISTA2[4]="cp /etc/$APP/$APP.conf ~/$APP.conf.copia"
    SOL[1]="  grep -r puerto /etc/$APP      → $PUERTO_OK$( [ -n "$PUERTO_LOCAL" ] && printf '\n      # el principal dice %s, pero conf.d/90-local.conf lo pisa: lo de conf.d se lee después' "$PUERTO")"
    SOL[2]="  ls -lt /var/log/$APP      → $NUEVO (el de arriba)"
    SOL[3]="  grep -r datos /etc/$APP   → $DATOS"
    SOL[4]="  cp /etc/$APP/$APP.conf ~/$APP.conf.copia"
    VARIANTE="$HOST · $APP · puerto $PUERTO_OK${PUERTO_LOCAL:+ (pisado; el principal dice $PUERTO)} · log $NUEVO · datos $DATOS"
}

_conf() {
    cat <<EOF
# Configuración de $APP (Cooperativa El Telar)
# Los archivos de /etc/$APP/conf.d/*.conf se leen DESPUÉS de este y pisan lo que diga acá.

[servidor]
nombre = $APP
$( (( NIVEL >= 2 )) && echo "#puerto = 8080        (el puerto viejo, antes de la mudanza)")
puerto = $PUERTO
escuchar_en = 0.0.0.0

[rutas]
programa = /opt/$APP/bin/$APP
logs = /var/log/$APP
datos = $DATOS
EOF
}

preparar() {
    srv_nombre "$HOST"
    _conf | srv_archivo "/etc/$APP/$APP.conf"
    if [ -n "$PUERTO_LOCAL" ]; then
        printf '# ajuste local (Marta, %s): el %s ya lo usa otra cosa\n[servidor]\npuerto = %s\n' "2026-11-28" "$PUERTO" "$PUERTO_LOCAL" \
            | srv_archivo "/etc/$APP/conf.d/90-local.conf"
    else
        en_srv "install -d /etc/$APP/conf.d"
    fi
    printf '#!/bin/sh\necho "%s: la aplicación de la Cooperativa"\n' "$APP" | srv_archivo "/opt/$APP/bin/$APP" root:root 755
    en_srv "install -d $DATOS && echo 'registro 1' > $DATOS/registros.db && echo 'v1' > $DATOS/version"
    # los logs: fechas de modificación que no siguen el abecedario; NUEVO es el más reciente
    local j=0 f d
    local -a fechas=("2026-12-11 06:00" "2026-12-09 23:10" "2026-12-12 17:25")
    en_srv "install -d -o syslog -g adm -m 755 /var/log/$APP"
    for f in "${LOGS[@]}"; do
        if [ "$f" = "$NUEVO" ]; then d="2026-12-13 08:41"; else d=${fechas[j]}; j=$(( j + 1 )); fi
        en_srv "printf '%s inicio\n%s fin\n' '$d' '$d' > /var/log/$APP/$f; touch -d '$d' /var/log/$APP/$f; chown syslog:adm /var/log/$APP/$f; chmod 640 /var/log/$APP/$f"
    done
}

historia() {
    cat <<EOF
Marta: "En $HOST corre $APP, la aplicación que hizo un proveedor que ya no está. Nadie sabe bien
dónde dejó cada cosa. Necesito tres datos para el inventario: en qué puerto atiende, cuál de sus
logs se escribió último y dónde guarda los datos. Y copiate la configuración, que la vas a
necesitar."
EOF
}

GUIA_TIT[1]="El mapa de un servidor"
guia_1() {
    cat <<'EOF'
Ya viste el FHS en el Aula. En un servidor, una aplicación suele quedar repartida así:

   /opt/APP/          el programa, si vino "de afuera" (no de un paquete del sistema)
   /etc/APP/          la configuración: lo que un admin edita
   /var/log/APP/      lo que la aplicación cuenta que hace (los logs)
   /var/lib/APP/      sus datos internos (bases, estado)
   /srv/APP/          los datos que el servidor "sirve" (algunos los ponen acá en vez de /var/lib)

No es obligatorio, es una convención. Por eso lo primero es buscar en la configuración, que dice
dónde está cada cosa.
EOF
}

GUIA_TIT[2]="Buscar en la configuración: grep -r"
guia_2() {
    cat <<'EOF'
grep ya lo conocés. Con -r busca en TODOS los archivos de una carpeta y sus subcarpetas, y te dice
en qué archivo está cada coincidencia:

   grep -r puerto /etc/pedidos

      /etc/pedidos/pedidos.conf:puerto = 8443
      └ archivo                 └ la línea

Si no sabés en qué carpeta está:  grep -r pedidos /etc  (puede tardar y quejarse de archivos que
no podés leer: 2>/dev/null los calla).

La convención conf.d: muchos programas leen el archivo principal y después todo lo que hay en una
carpeta conf.d (o *.d). Lo que se lee después PISA lo anterior. Si grep te muestra el mismo dato en
dos archivos, leé el comentario del principal: ahí dice cuál manda. Y las líneas que empiezan con #
son comentarios: no cuentan.
EOF
}

GUIA_TIT[3]="El log más reciente: ls -lt"
guia_3() {
    cat <<'EOF'
ls ordena por nombre. Para ordenar por fecha de modificación:

   ls -lt /var/log/pedidos       el más nuevo ARRIBA
   ls -ltr /var/log/pedidos      al revés (-r): el más nuevo abajo, cerca del prompt

En un servidor esto se usa todo el tiempo: "¿cuál fue el último log que se escribió?", "¿qué
archivo cambió alguien hoy?". El nombre no siempre te lo dice.
EOF
}

GUIA_TIT[4]="Copiar algo de /etc para leerlo"
guia_4() {
    cat <<'EOF'
Antes de tocar una configuración, muchos admins se copian el archivo a su carpeta para leerlo, compararlo
o anotarlo, sin riesgo de romper el original:

   cp /etc/pedidos/pedidos.conf ~/pedidos.conf.copia

Leer /etc no necesita permisos especiales (casi todo es legible). ESCRIBIR ahí sí: eso viene en el
módulo 2.
EOF
}

verificar_1() { resp_num "el puerto de $APP" "$PUERTO_OK" 0; }
verificar_2() { resp_eq "el log más reciente" "$NUEVO" "/var/log/$APP/$NUEVO"; }
verificar_3() { resp_eq "la carpeta de datos" "$DATOS" "$DATOS/"; }
verificar_4() {
    local f=/home/$CUENTA/$APP.conf.copia
    if ! en_srv "test -f $f"; then fail "la copia de la configuración" "$f" "no está"; return; fi
    if en_srv "cmp -s /etc/$APP/$APP.conf $f"; then pass "la copia de la configuración es igual al original"
    else fail "la copia de la configuración es igual al original" "el mismo contenido que /etc/$APP/$APP.conf" "otro contenido"; fi
}

resolver_1() { echo "$PUERTO_OK"; }
resolver_2() { en_srv "ls -t /var/log/$APP | head -n 1"; }
resolver_3() { echo "$DATOS"; }
resolver_4() { en_srv_como "$CUENTA" "cp /etc/$APP/$APP.conf ~/$APP.conf.copia"; }
mutante_1() { if [ -n "$PUERTO_LOCAL" ]; then echo "$PUERTO"; else echo 8080; fi; }   # el del principal (pisado)
mutante_2() { en_srv "ls /var/log/$APP | tail -n 1"; }                                    # el último del abecedario
mutante_3() { echo "/var/lib/$APP-viejo"; }
mutante_4() { en_srv_como "$CUENTA" "cp /etc/$APP/conf.d/90-local.conf ~/$APP.conf.copia 2>/dev/null || echo x > ~/$APP.conf.copia"; }

pista3_1() { echo "Del manual:"; echo; man_opcion grep -r 4; }
pista3_2() { echo "Del manual:"; echo; man_opcion ls -t 3; man_opcion ls -r 3; }

despues() {
    cat <<EOF
- Programa en /opt (o /usr), configuración en /etc, logs en /var/log, datos en /var/lib o /srv.
- grep -r PALABRA /etc/APP encuentra el dato y te dice en qué archivo está.
- conf.d: lo que se lee después pisa lo anterior. Ante dos valores, el comentario del principal manda.
- ls -lt: por fecha, el más nuevo arriba. El nombre de un log no dice cuándo se escribió.
- Leer /etc no necesita nada; cambiarlo, sí (módulo 2).
Para explorar: man grep → /-l (solo los nombres de archivo) y /-n (el número de línea).
Variante: $VARIANTE
EOF
}

preguntas() {
    cat <<'EOF'
Si el puerto aparece en dos archivos de /etc/APP, ¿cómo sabés cuál usa la aplicación?
¿Por qué conviene buscar en la configuración en vez de adivinar la carpeta por convención?
¿Qué diferencia hay entre /var/log y /var/lib?
EOF
}
