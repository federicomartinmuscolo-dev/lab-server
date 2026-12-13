# Reto de lab-server · módulo 2: cambiar la configuración sin romperla. Editar un archivo de /etc
# que es de root: sudo con sed -i.bak (o un editor), anclar para no cambiar de más (el comentario y
# max_conexiones_admin desde el nivel 1), una sección con un rango (nivel 2), y que el archivo siga
# siendo de root con sus permisos. Spoiler: contiene la solución.

RETO_ID=editar-config
RETO_TITULO="Cambiar la configuración sin romperla (con sudo)"
RETO_MODULO=2
RETO_MINUTOS=20
RETO_NUEVO="sudo sed -i.bak sudoedit stat"
RETO_REQUIERE=""

_APPS=(pedidos stock turnos socios)

plan() {
    elegir telar-app telar-web01; HOST=$E
    elegir "${_APPS[@]}"; APP=$E
    CONF=/etc/$APP/$APP.conf
    rnd_entre 20 60; MAX=$R
    rnd_entre 100 250; NUEVO_MAX=$R
    elegir mantenimiento lectura cerrado; MODO_NUEVO=$E
    local l=()
    l+=("# $APP · Cooperativa El Telar")
    l+=("# max_conexiones: cuántos usuarios a la vez. Antes era: max_conexiones = 50")
    (( NIVEL >= 1 )) && l+=("#max_conexiones = 50")
    l+=("[general]")
    l+=("max_conexiones = $MAX")
    (( NIVEL >= 1 )) && l+=("max_conexiones_admin = 5")
    l+=("idioma = es")
    l+=("[pruebas]")
    l+=("modo = normal")
    l+=("[produccion]")
    l+=("modo = normal")
    l+=("[correo]")
    l+=("servidor = correo.telar.coop")
    ORIG=$(printf '%s\n' "${l[@]}")$'\n'
    OK=${ORIG/$'\n'"max_conexiones = $MAX"$'\n'/$'\n'"max_conexiones = $NUEVO_MAX"$'\n'}
    if (( NIVEL >= 2 )); then
        OK=$(sed "/^\[produccion\]/,/^\[/ s/^modo = .*/modo = $MODO_NUEVO/" <<< "$OK")$'\n'
    fi

    OBJ_TXT[1]="En $CONF, cambiá max_conexiones (el de la sección [general]) a $NUEVO_MAX.$( (( NIVEL >= 2 )) && echo " Y el modo de la sección [produccion] (solo esa) a $MODO_NUEVO.") Nada más del archivo cambia."
    OBJ_TIPO[1]=tarea
    OBJ_TXT[2]="Dejá el original como $CONF.bak, exactamente como estaba."
    OBJ_TIPO[2]=tarea
    OBJ_TXT[3]="Que $CONF siga siendo de root, con los mismos permisos (rw-r--r--)."
    OBJ_TIPO[3]=tarea

    PISTA1[1]="El archivo es de root: ¿qué pasa si lo intentás editar como alumno? Probá primero SIN cambiar nada, mirando la salida.$( (( NIVEL >= 1 )) && echo " ¿Cuántas líneas tienen 'max_conexiones'?")"
    PISTA2[1]="sudo sed -i.bak 's/^max_conexiones = .*/max_conexiones = $NUEVO_MAX/' $CONF  (probalo antes sin sudo ni -i: sed '…' $CONF | diff $CONF -)$( (( NIVEL >= 2 )) && echo "   · para [produccion]: una dirección con rango, '/^\\[produccion\\]/,/^\\[/ s/…/…/'")"
    PISTA1[2]="¿Qué opción de sed guarda una copia antes de cambiar? ¿Y qué pasa con esa copia si corrés el comando dos veces?"
    PISTA2[2]="-i.bak (pegado). Si ya lo corriste dos veces, el .bak tiene la versión cambiada: server reiniciar y de nuevo, una sola vez."
    PISTA1[3]="¿Cómo ves el dueño y los permisos? ¿Lo editaste en el lugar, o lo copiaste a tu carpeta y lo trajiste de vuelta?"
    PISTA2[3]="ls -l $CONF · sudo sed -i conserva el dueño. Si quedó a tu nombre: sudo chown root:root y sudo chmod 644."
    SOL[1]="  sed 's/^max_conexiones = .*/max_conexiones = $NUEVO_MAX/' $CONF | diff $CONF -      (probar: no cambia nada)
  sudo sed -i.bak 's/^max_conexiones = .*/max_conexiones = $NUEVO_MAX/' $CONF$( (( NIVEL >= 2 )) && printf '\n  sudo sed -i %s %s\n      # OJO: el segundo -i SIN .bak, o pisa el respaldo con la versión ya cambiada' "'/^\\[produccion\\]/,/^\\[/ s/^modo = .*/modo = $MODO_NUEVO/'" "$CONF")
      # sin ^: también cambia el comentario '#max_conexiones' y max_conexiones_admin"
    SOL[2]="  (lo deja el -i.bak de arriba, la primera vez)"
    SOL[3]="  ls -l $CONF     → -rw-r--r-- root root
      # sudo sed -i y sudoedit respetan dueño y permisos. cp a tu carpeta, editar y mv de vuelta, no."
    VARIANTE="$HOST · $CONF · max $MAX → $NUEVO_MAX$( (( NIVEL >= 2 )) && echo " · [produccion] modo → $MODO_NUEVO")"
}

preparar() {
    srv_nombre "$HOST"
    printf '%s' "$ORIG" | srv_archivo "$CONF" root:root 644
}

historia() {
    cat <<EOF
Marta: "Ventas se queja de que $APP rechaza gente a la hora pico. El proveedor dice que subamos
max_conexiones a $NUEVO_MAX.$( (( NIVEL >= 2 )) && echo " Y que pongamos producción en modo $MODO_NUEVO mientras tanto.") Hacelo vos, pero con el método de la casa:
probar antes, dejar el .bak, y que el archivo quede como estaba en todo lo demás."
EOF
}

GUIA_TIT[1]="Por qué no podés, y sudo"
guia_1() {
    cat <<'EOF'
Los archivos de /etc son de root. Vos (alumno) los podés LEER, pero no cambiar:

   sed -i 's/…/…/' /etc/pedidos/pedidos.conf
   sed: couldn't open temporary file /etc/pedidos/sedAbC123: Permission denied

(-i crea un archivo temporal en la MISMA carpeta: lo viste en el Aula. En /etc no podés crear nada.)

sudo corre UN comando como root:

   sudo sed -i.bak 's/…/…/' /etc/pedidos/pedidos.conf
   [sudo] password for alumno:            ← TU contraseña, no la de root

sudo funciona porque estás en el grupo sudo, y deja registro de cada uso en /var/log/auth.log
(con tu nombre y el comando). Por eso se usa para el comando que lo necesita, y no "sudo para todo".
EOF
}

GUIA_TIT[2]="El método: probar, respaldar, cambiar, comprobar"
guia_2() {
    cat <<'EOF'
Lo mismo que en sed-en-el-lugar, ahora sobre un archivo de verdad:

   1. Probar SIN sudo y SIN -i (leer sí podés): qué cambiaría
         sed 's/^max_conexiones = .*/max_conexiones = 120/' /etc/pedidos/pedidos.conf | diff /etc/pedidos/pedidos.conf -

   2. Cambiar con respaldo, UNA vez
         sudo sed -i.bak 's/^max_conexiones = .*/max_conexiones = 120/' /etc/pedidos/pedidos.conf

   3. Comprobar
         diff /etc/pedidos/pedidos.conf.bak /etc/pedidos/pedidos.conf     ← solo la línea que querías
         ls -l /etc/pedidos/                                               ← dueño y permisos

Anclá (^): '#max_conexiones' y 'max_conexiones_admin' también contienen max_conexiones.
Para cambiar algo solo en una sección, la dirección con rango de sed-direcciones:
   '/^\[produccion\]/,/^\[/ s/^modo = .*/modo = mantenimiento/'
Si hacés DOS cambios con sed, el segundo -i sin .bak (o pisa el respaldo).
EOF
}

GUIA_TIT[3]="Con un editor: sudoedit (y lo que NO hay que hacer)"
guia_3() {
    cat <<'EOF'
Si preferís un editor:

   sudoedit /etc/pedidos/pedidos.conf

sudoedit copia el archivo, te abre el editor (nano, si no configuraste otro) como VOS, y al
guardar y salir lo pone en su lugar como root, sin tocar dueño ni permisos. (En nano: Ctrl+O
guarda, Ctrl+X sale.) Antes, el respaldo a mano:  sudo cp -p /etc/pedidos/pedidos.conf{,.bak}
(-p conserva dueño, permisos y fecha · {,.bak} es bash para "el mismo nombre, y con .bak").

Lo que NO: copiarlo a tu carpeta, editarlo y traerlo con sudo mv. El archivo queda a TU nombre
y con tus permisos, y hay programas que se niegan a arrancar si su configuración no es de root.
Lo vas a ver en el objetivo 3.
EOF
}

verificar_1() {
    local enc; enc=$(en_srv "cat $CONF 2>/dev/null; printf x"); enc=${enc%x}
    if [ "$enc" = "$OK" ]; then pass "$CONF tiene el cambio pedido y nada más"
    else
        local d; d=$(diff <(printf '%s' "$OK") <(printf '%s' "$enc") | grep -c '^[<>]')
        fail "$CONF tiene el cambio pedido y nada más" "solo $( (( NIVEL >= 2 )) && echo "esas dos líneas" || echo "esa línea") cambiada(s)" "$d línea(s) distinta(s) de lo esperado"
    fi
}
verificar_2() {
    local enc; enc=$(en_srv "cat $CONF.bak 2>/dev/null; printf x"); enc=${enc%x}
    if ! en_srv "test -f $CONF.bak"; then fail "$CONF.bak" "el original" "no está"
    elif [ "$enc" = "$ORIG" ]; then pass "$CONF.bak es el original"
    else fail "$CONF.bak es el original" "el archivo como estaba" "otro contenido (¿el -i.bak corrió dos veces?)"; fi
}
verificar_3() {
    local enc; enc=$(en_srv "cat $CONF 2>/dev/null; printf x"); enc=${enc%x}
    [ "$enc" = "$OK" ] || { fail "$CONF sigue de root:root con rw-r--r--" "primero, el cambio del objetivo 1" "el archivo todavía no tiene el cambio"; return; }
    check_eq "$CONF sigue de root:root con rw-r--r--" "root:root 644" "$(en_srv "stat -c '%U:%G %a' $CONF 2>/dev/null")"
}

_bien() {   # desde el original, siempre (las pruebas lo corren después de los errores típicos)
    printf "%s" "$ORIG" | srv_archivo "$CONF" root:root 644; en_srv "rm -f $CONF.bak"
    en_srv "sed -i.bak 's/^max_conexiones = .*/max_conexiones = $NUEVO_MAX/' $CONF"
    (( NIVEL >= 2 )) && en_srv "sed -i '/^\[produccion\]/,/^\[/ s/^modo = .*/modo = $MODO_NUEVO/' $CONF"
    return 0
}
resolver_1() { _bien; }
resolver_2() { _bien; }
resolver_3() { _bien; }
mutante_1() {
    if (( NIVEL == 0 )); then en_srv "sed -i.bak 's/max_conexiones = $MAX/max_conexiones = $NUEVO_MAX/; s/^idioma.*/idioma=es/' $CONF"   # tocó otra cosa
    else en_srv "sed -i.bak 's/max_conexiones = .*/max_conexiones = $NUEVO_MAX/' $CONF"; fi                                             # sin ^: el comentario y _admin
}
mutante_2() { en_srv "cp $CONF $CONF.ok; sed -i.bak 's/^max_conexiones = .*/max_conexiones = $NUEVO_MAX/' $CONF; sed -i.bak 's/^idioma = es/idioma = es/' $CONF; rm $CONF.ok"; }   # dos -i.bak
mutante_3() {   # editado en su carpeta y traído con mv: el contenido bien, pero queda de alumno
    en_srv "cp $CONF $CONF.bak; cp $CONF /home/$CUENTA/x.conf; chown $CUENTA:$CUENTA /home/$CUENTA/x.conf"
    en_srv_como "$CUENTA" "sed -i 's/^max_conexiones = .*/max_conexiones = $NUEVO_MAX/' ~/x.conf"
    (( NIVEL >= 2 )) && en_srv_como "$CUENTA" "sed -i '/^\\[produccion\\]/,/^\\[/ s/^modo = .*/modo = $MODO_NUEVO/' ~/x.conf"
    en_srv "mv /home/$CUENTA/x.conf $CONF"
}

pista3_1() { echo "Del manual:"; echo; man_opcion sed -i 5; }
pista3_3() { echo "Del manual:"; echo; man_extracto sudoedit '^ *-e, --edit' '^ *-[a-zA-Z], --' 12; }

despues() {
    cat <<EOF
- /etc es de root: se lee sin nada, se cambia con sudo. sudo pide TU contraseña y deja registro.
- El método: probar (sin sudo ni -i, con | diff), cambiar con -i.bak una vez, comprobar con diff y ls -l.
- Anclá: ^max_conexiones no agarra el comentario ni max_conexiones_admin.
- Dos cambios con sed: el segundo -i sin .bak.
- sudo sed -i y sudoedit conservan dueño y permisos. Copiar a tu carpeta y volver con mv, no.
Para explorar: man sudo → /-l (qué te deja hacer sudo) · man stat → /%a (los permisos en número).
Variante: $VARIANTE
EOF
}

preguntas() {
    cat <<'EOF'
¿Por qué sed -i sin sudo falla en /etc aunque el archivo sea legible?
¿Qué queda en el .bak si corrés dos veces sudo sed -i.bak? ¿Cómo lo evitás con dos cambios?
¿Por qué un archivo de configuración que quedó a nombre de alumno es un problema, si el contenido está bien?
EOF
}
