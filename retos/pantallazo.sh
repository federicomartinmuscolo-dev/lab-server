# Reto de lab-server · módulo 0: el pantallazo. Tu primer día: entrar por SSH, leer el prompt,
# saber en qué máquina estás y qué sistema tiene, mirar alrededor con lo que ya sabés, leer la nota
# de la jefa y dejar una respuesta. Siempre guiado. Spoiler: contiene la solución.

RETO_ID=pantallazo
RETO_TITULO="Tu primer día: entrar y mirar alrededor"
RETO_MODULO=0
RETO_MINUTOS=20
RETO_NUEVO="ssh exit hostname whoami /etc/os-release"
RETO_REQUIERE=""
RETO_SOLO_GUIADO=1

_NOMBRES=(telar-web01 telar-app telar-intranet telar-datos)
_ROLES=("la página web" "la aplicación de pedidos" "la intranet" "los archivos compartidos")
_GENTE=(marta julian sofia nicolas laura ramiro carla)
_PALABRAS=(lanzadera urdimbre trama bobina ovillo telar hilado)

plan() {
    rnd 4; HOST=${_NOMBRES[R]}; ROL=${_ROLES[R]}
    local -a otros; tomar _GENTE 7 otros
    rnd_entre 2 4; local n=$R
    GENTE=(marta)
    local p; for p in "${otros[@]}"; do [ "$p" = marta ] || GENTE+=("$p"); (( ${#GENTE[@]} >= n )) && break; done
    CARPETAS=$(( ${#GENTE[@]} + 2 ))          # + alumno + ubuntu (la cuenta que trae la imagen)
    elegir "${_PALABRAS[@]}"; rnd_entre 10 99; PALABRA="$E-$R"

    OBJ_TXT[1]="Entrá al servidor por SSH con tu cuenta ($CUENTA)."
    OBJ_TIPO[1]=tarea
    OBJ_TXT[2]="¿Cómo se llama el servidor (su nombre de máquina)?"
    OBJ_TIPO[2]=pregunta
    OBJ_TXT[3]="¿Qué versión de Ubuntu tiene? (el número, por ejemplo 22.04)"
    OBJ_TIPO[3]=pregunta
    OBJ_TXT[4]="¿Cuántas carpetas hay en /home? (cada una es la carpeta personal de alguien)"
    OBJ_TIPO[4]=pregunta
    OBJ_TXT[5]="Marta te dejó una nota en tu carpeta personal del servidor. ¿Cuál es la palabra clave?"
    OBJ_TIPO[5]=pregunta
    OBJ_TXT[6]="Contestale: dejá en tu carpeta personal DEL SERVIDOR un archivo recibido.txt con tu nombre."
    OBJ_TIPO[6]=tarea

    PISTA1[1]="¿Desde dónde se entra? Desde la terminal de tu VM. ¿Qué datos necesitás? Mirá server acceso."
    PISTA2[1]="El comando es ssh, y lleva cuenta@máquina. La primera vez te pregunta si confiás en la máquina (yes) y después la contraseña, que no se ve mientras la tipeás. Está en la guía, parte 1."
    PISTA1[2]="Mirá el prompt cuando estás adentro: usuario@MÁQUINA:carpeta. ¿Hay un comando que lo diga solo?"
    PISTA2[2]="El comando se llama igual que lo que buscás, en inglés: 'nombre de host'. Guía, parte 2."
    PISTA1[3]="La versión del sistema está escrita en un archivo de configuración, en /etc. ¿Cuál tendrá 'os' y 'release' en el nombre?"
    PISTA2[3]="cat /etc/os-release, y buscá la línea VERSION_ID."
    PISTA1[4]="Es lo mismo que en tu VM: listar una carpeta y contar."
    PISTA2[4]="ls /home te las muestra; ls /home | wc -l las cuenta."
    PISTA1[5]="Al entrar, ¿en qué carpeta quedás? Mirá qué hay ahí."
    PISTA2[5]="ls en tu carpeta personal (~) y después cat del archivo de la nota."
    PISTA1[6]="¿Dónde estás cuando lo creás: en tu VM o en el servidor? Fijate el prompt."
    PISTA2[6]="Adentro del servidor, en ~: echo 'Tu Nombre' > recibido.txt"

    SOL[1]="  ssh $CUENTA@<IP>      (la IP la muestra server acceso; contraseña: $CLAVE)
      # la primera vez: 'Are you sure you want to continue connecting?' → yes"
    SOL[2]="  hostname        → $HOST   (también se ve en el prompt: $CUENTA@$HOST)"
    SOL[3]="  cat /etc/os-release     → la línea VERSION_ID"
    SOL[4]="  ls /home | wc -l        → $CARPETAS"
    SOL[5]="  ls ~   y   cat ~/nota-de-marta.txt      → $PALABRA"
    SOL[6]="  echo 'Tu Nombre' > ~/recibido.txt     (adentro del servidor; si lo hacés en tu VM, queda en tu VM)"
    VARIANTE="$HOST · ${#GENTE[@]} personas (${GENTE[*]}) · palabra $PALABRA"
}

preparar() {
    srv_nombre "$HOST"
    local p
    for p in "${GENTE[@]}"; do en_srv "id $p >/dev/null 2>&1 || useradd -m -s /bin/bash $p"; done
    srv_archivo "/home/$CUENTA/nota-de-marta.txt" "$CUENTA:$CUENTA" 644 <<EOF
¡Hola! Soy Marta, de sistemas. Bienvenido/a al equipo de la Cooperativa El Telar.

Este es $HOST, el servidor de $ROL. Ya tenés tu cuenta ($CUENTA) y permiso de sudo:
con cuidado, que acá adentro se puede romper de verdad.

Para confirmarme que leíste esto, la palabra clave es: $PALABRA

Y dejame un archivo recibido.txt en tu carpeta, con tu nombre, así sé que ya entraste.
Marta
EOF
}

historia() {
    cat <<EOF
Primer día en la Cooperativa El Telar. Marta, la jefa de sistemas, te mandó un mensaje:

  "Te di acceso a $HOST, el servidor de $ROL. Entrá, mirá un poco cómo es, y leé la nota que
   te dejé en tu carpeta. No toques nada todavía: hoy es para conocerlo."

Un servidor es una computadora sin pantalla que vive en otro lado: se maneja desde tu terminal,
por la red. Este es tu primer contacto. Tomate el tiempo de leer cada cosa que aparece.
EOF
}

GUIA_TIT[1]="Qué es entrar a un servidor, y cómo se hace (ssh)"
guia_1() {
    cat <<EOF
Hasta ahora todo pasó en TU máquina (la VM). Un servidor es OTRA máquina: tiene sus propios
archivos, sus usuarios y sus programas. Para trabajar en ella se abre una terminal remota con ssh:

   ssh $CUENTA@<IP>

      ssh          el programa (Secure SHell): abre una terminal en otra máquina, cifrada
      $CUENTA       la cuenta con la que entrás (en el servidor, no en tu VM)
      @<IP>        la máquina: su dirección en la red (te la da: server acceso)

La primera vez pasa esto:

   The authenticity of host '…' can't be established.
   ED25519 key fingerprint is SHA256:…
   Are you sure you want to continue connecting (yes/no/[fingerprint])?

ssh no conoce a esa máquina y te pregunta si confiás. Escribí yes (la palabra entera). La
guarda en ~/.ssh/known_hosts y no te lo vuelve a preguntar. Si un día cambia, ssh se queja: es la
protección contra alguien que se haga pasar por el servidor.

Después te pide la contraseña ($CLAVE). Mientras la tipeás NO se ve nada, ni asteriscos: es
normal. Enter, y estás adentro.

Fijate cómo cambió el prompt:

   $CUENTA@$HOST:~\$
   │       │      └ la carpeta donde estás (~ = tu carpeta personal, en ESE servidor)
   │       └ la máquina: ya no es tu VM
   └ la cuenta

Para volver a tu VM:  exit  (o Ctrl+D). El prompt vuelve a ser el de tu VM.

Hacé el objetivo 1 ahora: entrá, mirá el prompt, salí con exit y volvé a entrar.
EOF
}

GUIA_TIT[2]="¿Dónde estoy? El nombre, la cuenta y el sistema"
guia_2() {
    cat <<'EOF'
Lo primero que hace cualquier admin al entrar a una máquina es ubicarse. Tres comandos:

   hostname            el nombre de la máquina (el mismo del prompt)
   whoami              con qué cuenta estás ("¿quién soy?")
   pwd                 en qué carpeta (ya lo conocés)

Y qué sistema tiene. Está escrito en un archivo:

   cat /etc/os-release

      NAME="Ubuntu"
      VERSION_ID="…"        ← el número de la versión
      PRETTY_NAME="…"       ← el nombre completo, para humanos

/etc es la carpeta de configuración (lo viste en el Aula). os-release es el "documento de
identidad" del sistema: lo leen los programas que necesitan saber dónde están.

Con esto respondés los objetivos 2 y 3:   server responder 2 <nombre>   (desde tu VM)
EOF
}

GUIA_TIT[3]="Lo que ya sabés sirve igual"
guia_3() {
    cat <<'EOF'
Adentro del servidor la terminal es la misma: ls, cd, cat, wc, find, grep… funcionan igual que en
tu VM. Solo cambia la máquina sobre la que actúan.

   ls /home               las carpetas personales: una por cada persona con cuenta
   ls /home | wc -l       cuántas son (wc -l cuenta las líneas que le llegan)

   ls ~                   lo que hay en tu carpeta personal del servidor
   cat ~/archivo.txt      leer un archivo

Y para crear un archivo con texto, como en el Aula:

   echo 'Ana Pérez' > recibido.txt

Ojo con DÓNDE lo creás: si lo hacés en la terminal de tu VM, el archivo queda en tu VM y el
servidor ni se entera. Mirá siempre el prompt antes de un comando que cambia algo.
EOF
}

GUIA_TIT[4]="Dos terminales: tu VM y el servidor"
guia_4() {
    cat <<'EOF'
El comando server (y el resto del lab) vive en TU VM, no en el servidor. Si lo tipeás adentro
del servidor, te va a decir "command not found". Dos formas de trabajar:

   1. Dos terminales (o dos pestañas): una con ssh adentro del servidor, otra en tu VM para
      server responder / server check. Es lo más cómodo, y lo que hacen los admins.

   2. Una sola: trabajás en el servidor, salís con exit, respondés en la VM, y volvés a entrar.

Cuando tengas todo:  server check   (en la VM)

Un último consejo de oficio: en un servidor, antes de cualquier comando que CAMBIA algo, mirá el
prompt. "¿Estoy en la máquina correcta, con la cuenta correcta, en la carpeta correcta?" Esa
pregunta evita la mitad de los desastres.
EOF
}

verificar_1() {
    if en_srv "grep -qE 'Accepted (password|publickey) for $CUENTA ' /var/log/auth.log 2>/dev/null \
               || journalctl -q --no-pager 2>/dev/null | grep -qE 'Accepted (password|publickey) for $CUENTA '"; then
        pass "el servidor registró tu ingreso por SSH"
    else
        fail "el servidor registró tu ingreso por SSH" "un ingreso de $CUENTA por ssh" "ninguno todavía"
    fi
}
verificar_2() { resp_eq "el nombre del servidor" "$HOST"; }
verificar_3() {
    local v; v=$(en_srv '. /etc/os-release; echo "$VERSION_ID"')
    local full; full=$(en_srv '. /etc/os-release; echo "$VERSION"' | grep -oE '^[0-9.]+')
    resp_eq "la versión de Ubuntu" "$v" "$v lts" "ubuntu $v" "ubuntu $v lts" "$full" "$full lts" "ubuntu $full lts"
}
verificar_4() { resp_num "las carpetas de /home" "$CARPETAS" 0; }
verificar_5() { resp_eq "la palabra clave de la nota" "$PALABRA"; }
verificar_6() {
    local f=/home/$CUENTA/recibido.txt
    if ! en_srv "test -f $f"; then fail "recibido.txt en tu carpeta del servidor" "el archivo en ~ del servidor" "no está"; return; fi
    if en_srv "test -s $f && [ \"\$(stat -c %U $f)\" = $CUENTA ]"; then pass "recibido.txt en tu carpeta del servidor, con texto"
    else fail "recibido.txt tiene tu nombre" "un archivo con texto" "vacío"; fi
}

# ── para las pruebas ────────────────────────────────────────────────────────
resolver_1() { prueba_ssh "true"; }
resolver_2() { echo "$HOST"; }
resolver_3() { en_srv '. /etc/os-release; echo "$VERSION_ID"'; }
resolver_4() { echo "$CARPETAS"; }
resolver_5() { echo "$PALABRA"; }
resolver_6() { en_srv_como "$CUENTA" "echo 'Ana Pérez' > ~/recibido.txt"; }
mutante_1() { en_srv_como "$CUENTA" true; }                  # entrar sin ssh no cuenta
mutante_2() { echo "srv"; }                                    # el nombre del contenedor, no el de la máquina
mutante_4() { echo "$(( CARPETAS - 1 ))"; }
mutante_6() { en_srv "echo 'Ana' > /root/recibido.txt"; }      # en otra carpeta

despues() {
    cat <<EOF
- ssh cuenta@máquina abre una terminal en OTRA máquina. Todo lo que tipeás ahí pasa allá.
- La pregunta de la huella (fingerprint) aparece una vez por máquina: ssh la recuerda en
  ~/.ssh/known_hosts y te avisa si cambia (podría ser alguien haciéndose pasar por el servidor).
- El prompt te dice dónde estás: cuenta@máquina:carpeta. Leelo antes de cada comando que cambia algo.
- Para ubicarte: hostname, whoami, pwd, y cat /etc/os-release para el sistema.
- exit (o Ctrl+D) te devuelve a tu VM. El lab (server …) vive en tu VM.
Para explorar: man ssh → /-p (otro puerto) y /-v (te muestra paso a paso cómo se conecta).
Variante: $VARIANTE
EOF
}

preguntas() {
    cat <<'EOF'
¿Por qué ssh te preguntó si confiabas en la máquina la primera vez, y no las siguientes?
Si creás recibido.txt en la terminal de tu VM, ¿por qué el check del servidor no lo ve?
¿Qué te dice el prompt alumno@telar-web01:~$ ? ¿Qué cambiaría si fuera root@telar-web01:/etc# ?
EOF
}
