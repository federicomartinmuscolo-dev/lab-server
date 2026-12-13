# Reto de lab-server · módulo 2: traer y llevar archivos entre tu VM y el servidor con scp: un
# archivo de ida, uno de vuelta, una carpeta entera (-r) desde el nivel 1, y una carpeta compartida
# de grupo como destino en el nivel 2. Spoiler: contiene la solución.

RETO_ID=traer-y-llevar
RETO_TITULO="Traer y llevar archivos: scp"
RETO_MODULO=2
RETO_MINUTOS=15
RETO_NUEVO="scp scp -r"
RETO_REQUIERE=""

_REPORTES=(ventas cobranzas stock socios)
_LISTAS=(precios-nuevos feriados proveedores turnos-enero)
_MESES=(2026-10 2026-11)

plan() {
    elegir telar-datos telar-app; HOST=$E
    elegir "${_REPORTES[@]}"; REP="$E-semana-$(( SEMILLA % 4 + 49 )).csv"
    elegir "${_LISTAS[@]}"; LISTA="$E.txt"
    elegir "${_MESES[@]}"; MES=$E
    rnd_entre 6 14; FILAS=$R
    rnd_entre 3 5; N_MES=$R
    if (( NIVEL >= 2 )); then ENTRADA=/srv/compartido/entrada; else ENTRADA=/home/$CUENTA/entrada; fi
    # el contenido (determinístico): el reporte y la lista
    local k
    REP_TXT="fecha,sucursal,monto"$'\n'
    for (( k = 1; k <= FILAS; k++ )); do rnd_entre 1000 99999; REP_TXT+="2026-12-$(printf %02d $k),sucursal-$(( k % 3 + 1 )),$R"$'\n'; done
    LISTA_TXT="# $LISTA (lo preparó administración en su máquina)"$'\n'
    for k in 1 2 3; do rnd_entre 100 999; LISTA_TXT+="item-$k $R"$'\n'; done

    OBJ_TXT[1]="Traé el reporte /srv/reportes/$REP del servidor a tu VM, a la carpeta ~/telar (mismo nombre)."
    OBJ_TIPO[1]=tarea
    OBJ_TXT[2]="Administración te pasó ~/telar/para-subir/$LISTA (en tu VM). Subilo al servidor, a $ENTRADA/."
    OBJ_TIPO[2]=tarea
    if (( NIVEL == 0 )); then
        OBJ_TXT[3]="¿Cuántas líneas tiene el reporte que trajiste (contando el encabezado)? Contalas en tu VM."
        OBJ_TIPO[3]=pregunta
    else
        OBJ_TXT[3]="Traé la carpeta /srv/reportes/$MES entera (con todo lo que tiene) a ~/telar/$MES en tu VM."
        OBJ_TIPO[3]=tarea
    fi

    PISTA1[1]="scp es cp entre máquinas: origen y destino, y uno de los dos es 'máquina:ruta'. ¿Desde qué terminal lo corrés: la VM o el servidor?"
    PISTA2[1]="Desde tu VM: scp $CUENTA@<IP>:/srv/reportes/$REP ~/telar/   (o con el atajo: scp srv:/srv/reportes/$REP ~/telar/)"
    PISTA1[2]="Es el mismo comando al revés: el origen es local y el destino, remoto. ¿Existe la carpeta de destino?"
    PISTA2[2]="scp ~/telar/para-subir/$LISTA srv:$ENTRADA/$( (( NIVEL < 2 )) && echo "   (si no existe: ssh srv 'mkdir -p ~/entrada', o entrás y la creás)")"
    PISTA1[3]="$( (( NIVEL == 0 )) && echo "Lo que trajiste está en tu VM: ¿con qué contabas líneas en el Aula?" || echo "cp copia carpetas con -r. ¿Y scp?")"
    PISTA2[3]="$( (( NIVEL == 0 )) && echo "wc -l ~/telar/$REP" || echo "scp -r srv:/srv/reportes/$MES ~/telar/")"
    SOL[1]="  scp srv:/srv/reportes/$REP ~/telar/          (desde la VM; srv = $CUENTA@<IP>)"
    SOL[2]="  $( (( NIVEL < 2 )) && echo "ssh srv 'mkdir -p ~/entrada'   y   ")scp ~/telar/para-subir/$LISTA srv:$ENTRADA/$( (( NIVEL >= 2 )) && printf '\n      # %s es del grupo compartido (rwxrwsr-x) y vos estás en él: podés escribir ahí' "$ENTRADA")"
    SOL[3]="$( (( NIVEL == 0 )) && echo "  wc -l ~/telar/$REP      → $(( FILAS + 1 ))" || echo "  scp -r srv:/srv/reportes/$MES ~/telar/      → crea ~/telar/$MES con sus $N_MES archivos")"
    VARIANTE="$HOST · trae $REP ($(( FILAS + 1 )) líneas) · sube $LISTA a $ENTRADA$( (( NIVEL >= 1 )) && echo " · carpeta $MES ($N_MES archivos)")"
}

preparar() {
    srv_nombre "$HOST"
    printf '%s' "$REP_TXT" | srv_archivo "/srv/reportes/$REP" root:root 644
    local k
    for (( k = 1; k <= N_MES; k++ )); do
        printf 'reporte %s parte %s\n' "$MES" "$k" | srv_archivo "/srv/reportes/$MES/parte-$k.csv" root:root 644
    done
    if (( NIVEL >= 2 )); then
        en_srv "getent group compartido >/dev/null || groupadd compartido; usermod -aG compartido $CUENTA
                install -d -o root -g compartido -m 2775 $ENTRADA"
    fi
    # tu lado (la VM): solo lo de este reto
    mkdir -p "$SRV_LOCAL/para-subir"
    rm -f "$SRV_LOCAL/$REP"; rm -rf "${SRV_LOCAL:?}/$MES"
    printf '%s' "$LISTA_TXT" > "$SRV_LOCAL/para-subir/$LISTA"
}

historia() {
    cat <<EOF
Marta: "Dos cosas rápidas con $HOST. Contaduría necesita el reporte $REP en su máquina, y yo no
tengo tiempo: traételo a tu VM y se lo paso yo. Y administración preparó $LISTA, que tiene que
quedar en el servidor.$( (( NIVEL >= 1 )) && echo " Ah, y traete todo lo de $MES, que lo quieren revisar.")"
EOF
}

GUIA_TIT[1]="scp: cp entre máquinas"
guia_1() {
    cat <<'EOF'
scp copia archivos por SSH (la misma cuenta, la misma contraseña). Es cp con una diferencia: el
origen o el destino puede estar en otra máquina, escrito como  cuenta@máquina:ruta

   Desde tu VM (no adentro del servidor):

   scp alumno@10.83.3.50:/srv/reportes/ventas.csv ~/telar/      TRAER: del servidor a tu VM
   scp ~/telar/lista.txt alumno@10.83.3.50:entrada/             LLEVAR: de tu VM al servidor
       └ origen                └ destino

   - Una ruta remota SIN / al principio es relativa a tu carpeta personal en el servidor
     (entrada/ = /home/alumno/entrada/).
   - Con el atajo de lab-server:  scp srv:/srv/reportes/ventas.csv ~/telar/
   - Te pide la contraseña cada vez (el módulo 7 te enseña a no tener que tipearla).

El error clásico: correr scp ADENTRO del servidor. Ahí "~/telar" es una carpeta del servidor, y el
archivo nunca llega a tu VM. Mirá el prompt.
EOF
}

GUIA_TIT[2]="Carpetas enteras y destinos que no existen"
guia_2() {
    cat <<'EOF'
Como cp, para una carpeta hace falta -r:

   scp -r srv:/srv/reportes/2026-11 ~/telar/       → crea ~/telar/2026-11 con todo adentro

scp no crea carpetas intermedias en el destino. Si la carpeta no existe, se queja
("No such file or directory"). Creala antes:

   ssh srv 'mkdir -p ~/entrada'        ← ssh también corre UN comando suelto y vuelve

Y podés escribir donde tus permisos te dejen: tu carpeta personal, o una carpeta de un grupo al que
pertenecés (id te dice cuáles).
EOF
}

_local_igual() {   # RUTA_SERVIDOR RUTA_VM → 0 si son iguales
    [ -f "$2" ] && cmp -s <(lxc exec "$CT" -- cat "$1" </dev/null 2>/dev/null) "$2"
}
verificar_1() {
    if [ ! -f "$SRV_LOCAL/$REP" ]; then fail "~/telar/$REP en tu VM" "el archivo traído" "no está en ~/telar de la VM"
    elif _local_igual "/srv/reportes/$REP" "$SRV_LOCAL/$REP"; then pass "~/telar/$REP está en tu VM, igual al del servidor"
    else fail "~/telar/$REP está en tu VM, igual al del servidor" "el mismo contenido" "otro contenido"; fi
}
verificar_2() {
    local f=$ENTRADA/$LISTA
    if ! en_srv "test -f $f"; then fail "$f en el servidor" "el archivo subido" "no está"; return; fi
    if cmp -s <(lxc exec "$CT" -- cat "$f" </dev/null) "$SRV_LOCAL/para-subir/$LISTA"; then pass "$LISTA está en el servidor, igual al de tu VM"
    else fail "$LISTA está en el servidor, igual al de tu VM" "el mismo contenido" "otro contenido"; fi
}
verificar_3() {
    if (( NIVEL == 0 )); then resp_num "las líneas del reporte" "$(( FILAS + 1 ))" 0; return; fi
    local k ok=0
    for (( k = 1; k <= N_MES; k++ )); do _local_igual "/srv/reportes/$MES/parte-$k.csv" "$SRV_LOCAL/$MES/parte-$k.csv" && ok=$(( ok + 1 )); done
    check_eq "~/telar/$MES tiene los archivos de la carpeta, iguales" "$N_MES" "$ok"
}

resolver_1() { prueba_scp "$CUENTA@$(srv_ip):/srv/reportes/$REP" "$SRV_LOCAL/"; }
resolver_2() { (( NIVEL < 2 )) && en_srv_como "$CUENTA" "mkdir -p ~/entrada"; prueba_scp "$SRV_LOCAL/para-subir/$LISTA" "$CUENTA@$(srv_ip):$ENTRADA/"; }
resolver_3() { if (( NIVEL == 0 )); then echo $(( FILAS + 1 )); else prueba_scp -r "$CUENTA@$(srv_ip):/srv/reportes/$MES" "$SRV_LOCAL/"; fi; }
mutante_1() { en_srv_como "$CUENTA" "mkdir -p ~/telar; cp /srv/reportes/$REP ~/telar/"; }       # lo "trajo" adentro del servidor
mutante_2() { en_srv_como "$CUENTA" "mkdir -p ~/entrada; echo x > $ENTRADA/$LISTA"; }   # escribió otra cosa (como alumno: después scp lo puede pisar)
mutante_3() {
    if (( NIVEL == 0 )); then echo "$FILAS"; else   # sin -r: solo la carpeta vacía
        mkdir -p "$SRV_LOCAL/$MES"; fi
}

pista3_3() { echo "Del manual:"; echo; man_opcion scp -r 3; }

despues() {
    cat <<EOF
- scp ORIGEN DESTINO, con cuenta@máquina:ruta del lado remoto. Se corre desde la máquina donde
  querés dejar (o desde donde sacás) el archivo LOCAL: casi siempre, tu VM.
- Ruta remota sin / = relativa a tu carpeta personal del otro lado.
- -r para carpetas. scp no crea carpetas intermedias: ssh srv 'mkdir -p …' antes.
- ssh srv 'comando' corre un comando suelto en el servidor y vuelve.
Para explorar: man scp → /-p (conserva fechas y permisos) · rsync (copia solo lo que cambió: el
que vas a usar para respaldos de verdad).
Variante: $VARIANTE
EOF
}

preguntas() {
    cat <<'EOF'
Si corrés scp adentro del servidor con destino ~/telar, ¿dónde queda el archivo?
¿Por qué scp te pide la contraseña? ¿Qué tiene que ver con ssh?
¿Qué diferencia hay entre  srv:entrada/  y  srv:/entrada/ ?
EOF
}
