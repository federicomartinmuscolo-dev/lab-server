# Reto de lab-server · módulo 1: ¿quién soy acá adentro? La identidad en un servidor: la cuenta
# (whoami), sus números y grupos (id), las cuentas de los demás, el kernel (uname -r) y de quién es
# cada carpeta (ls -ld). Spoiler: contiene la solución.

RETO_ID=quien-soy
RETO_TITULO="¿Quién soy acá adentro? Cuentas, grupos y el kernel"
RETO_MODULO=1
RETO_MINUTOS=15
RETO_NUEVO="whoami id groups uname"
RETO_REQUIERE=""

_GRUPOS=(web respaldos contaduria soporte reportes)
_GENTE=(marta julian sofia nicolas laura ramiro carla)
_PROYECTOS=(pedidos stock facturas socios turnos)

plan() {
    elegir telar-web01 telar-app telar-datos; HOST=$E
    local -a g; tomar _GRUPOS 3 g
    if (( NIVEL == 0 )); then EXTRA=("${g[0]}"); else EXTRA=("${g[0]}" "${g[1]}"); fi
    local -a p; tomar _GENTE 3 p
    PERSONA=${p[0]}; DUENO=${p[1]}; OTRA=${p[2]}
    # nivel 2: la persona tiene un UID fuera de la serie (la cuenta vino de otro servidor)
    if (( NIVEL >= 2 )); then rnd_entre 1500 1999; UIDP=$R; else UIDP=""; fi
    elegir "${_PROYECTOS[@]}"; PROY=$E
    GRUPO_PROY=${g[2]}

    OBJ_TXT[1]="Además de alumno, sudo y adm, Marta te sumó a $( (( ${#EXTRA[@]} == 1 )) && echo "un grupo más. ¿Cuál?" || echo "dos grupos más. ¿Cuáles? (separados por un espacio)")"
    OBJ_TIPO[1]=pregunta
    OBJ_TXT[2]="¿Qué número de usuario (UID) tiene la cuenta de $PERSONA?"
    OBJ_TIPO[2]=pregunta
    OBJ_TXT[3]="¿Qué versión del kernel corre el servidor? (completa, como la muestra el sistema)"
    OBJ_TIPO[3]=pregunta
    if (( NIVEL == 0 )); then
        OBJ_TXT[4]="¿Quién es el dueño (la cuenta) de la carpeta /srv/$PROY?"
    else
        OBJ_TXT[4]="¿Quién es el dueño de la carpeta /srv/$PROY, y de qué grupo es? (las dos cosas: cuenta grupo)"
    fi
    OBJ_TIPO[4]=pregunta

    PISTA1[1]="¿Qué comando te muestra tu cuenta con TODOS sus grupos? En la guía, parte 1."
    PISTA2[1]="id (sin nada) o groups. Fijate cuáles sobran: alumno, sudo y adm ya los sabés."
    PISTA1[2]="El mismo comando que te muestra tus números puede mostrar los de otra cuenta."
    PISTA2[2]="id $PERSONA  → el número después de uid="
    PISTA1[3]="El kernel no es Ubuntu: es el núcleo. ¿Qué comando 'nombra' al sistema (un-ame)?"
    PISTA2[3]="uname tiene una opción para la versión (release) del kernel: man uname → /-r"
    PISTA1[4]="ls muestra dueño y grupo en el listado largo. Pero ojo: ¿querés ver lo de ADENTRO de la carpeta, o la carpeta misma?"
    PISTA2[4]="ls -l /srv te muestra las carpetas de /srv con su dueño y grupo; ls -ld /srv/$PROY, solo esa."
    SOL[1]="  id      (o: groups)     → además de alumno, sudo y adm: ${EXTRA[*]}"
    SOL[2]="  id $PERSONA      → uid=…  (también: grep '^$PERSONA:' /etc/passwd, el tercer campo)"
    SOL[3]="  uname -r"
    SOL[4]="  ls -ld /srv/$PROY      → dueño $DUENO, grupo $GRUPO_PROY
      # ls -l /srv/$PROY (sin -d) lista lo de ADENTRO: los archivos pueden ser de otra persona"
    VARIANTE="$HOST · extra: ${EXTRA[*]} · $PERSONA${UIDP:+ (uid $UIDP)} · /srv/$PROY de $DUENO:$GRUPO_PROY"
}

preparar() {
    srv_nombre "$HOST"
    local g p
    for g in "${_GRUPOS[@]}"; do en_srv "getent group $g >/dev/null || groupadd $g"; done
    for p in "$DUENO" "$OTRA"; do en_srv "id $p >/dev/null 2>&1 || useradd -m -s /bin/bash $p"; done
    en_srv "id $PERSONA >/dev/null 2>&1 || useradd -m -s /bin/bash ${UIDP:+-u $UIDP} $PERSONA"
    for g in "${EXTRA[@]}"; do en_srv "usermod -aG $g $CUENTA"; done
    # la carpeta es de DUENO:GRUPO_PROY, pero los archivos de adentro son de OTRA (la trampa del ls sin -d)
    en_srv "install -d -o $DUENO -g $GRUPO_PROY -m 2775 /srv/$PROY
            for f in leeme.txt datos.csv; do echo '$PROY' > /srv/$PROY/\$f; chown $OTRA:$OTRA /srv/$PROY/\$f; done"
}

historia() {
    cat <<EOF
Marta: "Antes de darte tareas, quiero que sepas con qué cuenta trabajás y qué permisos tenés.
Te sumé a algunos grupos del equipo. Fijate cuáles, mirá las cuentas de los demás, y decime qué
kernel tiene $HOST: me lo pide el proveedor para un parche."
EOF
}

GUIA_TIT[1]="Tu cuenta y tus grupos: whoami, id y groups"
guia_1() {
    cat <<'EOF'
En Linux cada cuenta tiene un NÚMERO (el UID) y pertenece a uno o más GRUPOS. El sistema decide
qué podés hacer mirando esos números, no tu nombre.

   whoami         solo el nombre de la cuenta con la que estás
   id             todo: tu número, tu grupo principal y la lista de grupos

      uid=1001(alumno) gid=1001(alumno) groups=1001(alumno),4(adm),27(sudo),…
      │                │                 └ todos tus grupos: número(nombre)
      │                └ tu grupo principal (casi siempre, uno con tu mismo nombre)
      └ tu número de usuario

   groups         solo los nombres de tus grupos, en una línea

Dos grupos que vas a ver en todos los Ubuntu:
   sudo   los que pueden usar sudo (hacer cosas como administrador)
   adm    los que pueden leer los logs del sistema (/var/log)

id y groups también aceptan el nombre de OTRA cuenta:   id marta
EOF
}

GUIA_TIT[2]="Las cuentas de los demás: /etc/passwd"
guia_2() {
    cat <<'EOF'
Todas las cuentas del servidor están en /etc/passwd, una por línea, con los campos separados por ":".

   marta:x:1002:1002::/home/marta:/bin/bash
   │     │ │    │    │ │           └ el shell que se abre al entrar
   │     │ │    │    │ └ su carpeta personal
   │     │ │    │    └ un comentario (el nombre completo, si lo cargaron)
   │     │ │    └ su grupo principal (GID)
   │     │ └ su número (UID)
   │     └ la contraseña ya no se guarda acá (está en /etc/shadow, que solo lee root)
   └ el nombre

Las personas suelen tener UID desde 1000 para arriba. Los números chicos son cuentas del
sistema (servicios). Para una sola cuenta:   id marta   o   grep '^marta:' /etc/passwd
EOF
}

GUIA_TIT[3]="El kernel no es Ubuntu: uname"
guia_3() {
    cat <<'EOF'
Ubuntu es la DISTRIBUCIÓN: el conjunto de programas, cómo se instalan, cómo se configuran
(/etc/os-release te dijo cuál). El KERNEL es el núcleo: el programa que maneja el hardware, la
memoria y los procesos. Se actualiza aparte, y los parches de seguridad muchas veces son del kernel.

   uname          el nombre del sistema (Linux)
   uname -r       la versión del kernel (release), por ejemplo 6.8.0-45-generic
   uname -a       todo junto

Este servidor es un contenedor: comparte el kernel con tu VM. Si corrés uname -r en los dos, te
da lo mismo. Un servidor de verdad tiene el suyo.
EOF
}

GUIA_TIT[4]="¿De quién es? ls -l y ls -ld"
guia_4() {
    cat <<'EOF'
ls -l muestra el dueño y el grupo de cada cosa:

   drwxrwsr-x 2 marta web 4096 dic 13 10:00 pedidos
                │     └ el grupo
                └ el dueño (una cuenta)

La trampa: si le pasás una CARPETA, ls -l te muestra lo de ADENTRO, no la carpeta.

   ls -l /srv/pedidos      los archivos que hay adentro (y SU dueño)
   ls -ld /srv/pedidos     la carpeta misma (-d = "la carpeta, no su contenido")
   ls -l /srv              todas las carpetas de /srv, cada una con su dueño

En un servidor, una carpeta y sus archivos pueden ser de cuentas distintas. Fijate siempre qué
estás mirando.
EOF
}

verificar_1() { resp_conjunto "los grupos extra de tu cuenta" "${EXTRA[*]}"; }
verificar_2() { resp_num "el UID de $PERSONA" "$(en_srv "id -u $PERSONA")" 0; }
verificar_3() { local k; k=$(en_srv 'uname -r'); resp_eq "la versión del kernel" "$k" "linux $k"; }
verificar_4() {
    if (( NIVEL == 0 )); then resp_eq "el dueño de /srv/$PROY" "$DUENO"
    else resp_conjunto "dueño y grupo de /srv/$PROY" "$DUENO $GRUPO_PROY"; fi
}

resolver_1() { echo "${EXTRA[*]}"; }
resolver_2() { en_srv "id -u $PERSONA"; }
resolver_3() { en_srv 'uname -r'; }
resolver_4() { if (( NIVEL == 0 )); then echo "$DUENO"; else echo "$DUENO $GRUPO_PROY"; fi; }
mutante_1() { echo "alumno sudo adm"; }                     # los que ya sabía
mutante_2() { echo 1000; }                                   # el "primer usuario"
mutante_3() { en_srv '. /etc/os-release; echo "$VERSION_ID"'; }  # la versión de Ubuntu, no del kernel
mutante_4() { if (( NIVEL == 0 )); then echo "$OTRA"; else echo "$OTRA $OTRA"; fi; }   # ls -l sin -d

pista3_3() { echo "Del manual:"; echo; man_opcion uname -r 4; }
pista3_4() { echo "Del manual:"; echo; man_opcion ls -d 4; }

despues() {
    cat <<EOF
- Para el sistema no sos "alumno": sos el UID tal, con tales grupos. id te lo muestra todo.
- sudo y adm son los dos grupos "de admin" de Ubuntu: usar sudo y leer los logs.
- /etc/passwd tiene todas las cuentas: nombre:x:UID:GID:comentario:carpeta:shell.
- Distribución (os-release) y kernel (uname -r) son cosas distintas, y se parchean aparte.
- ls -l CARPETA muestra lo de adentro; ls -ld CARPETA, la carpeta. Dueño de la carpeta y de los
  archivos pueden ser distintos.
Para explorar: man id → /-u y /-n (id -un, id -Gn) · getent passwd marta (la forma "oficial").
Variante: $VARIANTE
EOF
}

preguntas() {
    cat <<'EOF'
¿Por qué el sistema decide los permisos por el UID y no por el nombre de la cuenta?
¿Qué te habilita estar en el grupo sudo? ¿Y en adm?
¿Por qué ls -l /srv/pedidos no te dice de quién es la carpeta pedidos?
EOF
}
