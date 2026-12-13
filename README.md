# lab-server · Tu primer trabajo en un servidor

Un laboratorio para **sentirte cómodo adentro de un servidor Linux**. Vas reto por reto, de lo más simple (entrar y saber dónde estás) a lo que hace un admin todos los días (leer logs, respaldar, cambiar una configuración con sudo, mover archivos).

Sos el admin junior de la **Cooperativa El Telar**, una organización inventada. Marta, la jefa de sistemas, te pide tareas. El **mentor** (Claude, con `/mentor`) te acompaña: te presenta cada reto, revisa lo que hiciste y te enseña el atajo que te faltó.

## Dónde encaja

```
Aula y Desafíos (lab-linux-bidimension)   aprendés y automatizás cada comando
          ↓
lab-server  ← acá                         lo usás adentro de un servidor, con soltura
          ↓
La guardia (lab-linux-on)                 atendés incidentes en servidores
          ↓
El Despacho                               auditás un servidor
```

## Cómo es

- **El servidor** es un contenedor en tu VM: otra máquina, con su nombre, sus usuarios y sus logs. Entrás como lo hace un admin, con `ssh srv`. Tu cuenta es `alumno`, con contraseña `alumno`, y tiene **sudo de verdad**.
- **Si rompés algo, no pasa nada:** `server reiniciar` lo deja como al empezar el reto, en segundos.
- **Cada reto se hace tres veces:**
  1. **guiado:** con una guía que explica cada comando nuevo;
  2. **libre:** otros datos, solo el objetivo;
  3. **repaso:** más adelante, mezclado con otros y con más trampas.
- **Los objetivos** son preguntas (`server responder 2 telar-web01`) o tareas. El motor mira **cómo quedó el servidor**, no qué comando usaste.

## Para empezar (una sola vez, en tu VM)

```bash
git clone git@github.com:federicomartinmuscolo-dev/lab-server.git ~/lab-server
cd ~/lab-server && bash install.sh
```

Abrí una terminal nueva y probá `server mapa`.

## Un día de práctica

En Claude, abrí una **conversación nueva en la carpeta `D:\lab-server`** y escribí **`/mentor`**. El mentor arma el reto y te dice qué hacer.

En tu VM, con **dos terminales**:

```bash
# terminal 1: adentro del servidor
ssh srv                     # (la primera vez: yes, y la contraseña alumno)
...                         # trabajás acá

# terminal 2: en tu VM
server guia                 # en modo guiado, empezá por acá
server responder 2 ...      # las preguntas
server check                # cuando creas que está
```

Cuando el check pase, decile **"listo"** al mentor: revisa lo que tipeaste y te hace una pregunta.

## Todos los comandos

| Comando | Qué hace |
| :-- | :-- |
| `server mapa` | los módulos y tus retos |
| `server empezar [RETO]` | el próximo reto (o ese) |
| `server` | la misión y los objetivos del reto en curso |
| `server guia [N\|lista]` | la guía, por partes |
| `server acceso` | cómo entrar al servidor |
| `server responder N RESPUESTA` | responde una pregunta |
| `server check` | revisa todo y cierra el reto |
| `server pista [N]` | ayuda para el objetivo N (la 3 es el manual) |
| `server reiniciar` | el servidor como al empezar el reto |
| `server solucion` | te rendís: muestra una solución |
| `server siguiente` · `server repaso` | el próximo reto · uno ya hecho, en modo repaso |
| `server dm` · `server historial` | el después · lo que tipeaste en el servidor |
| `server estado` · `server salir` | tus números · dejar el reto |

## Los módulos

| Módulo | Qué aprendés | Retos |
| :-- | :-- | :-- |
| 0 · El pantallazo | entrar por SSH, leer el prompt, ubicarte, mirar alrededor | `pantallazo` |
| 1 · Llegar y orientarse | tu cuenta y grupos, el kernel · disco, memoria y qué ocupa cada carpeta · dónde vive cada parte de una aplicación · quién entró al servidor | `quien-soy` · `recursos` · `mapa-del-servidor` · `quien-entro` |
| 2 · Trabajar sin romper | leer el log de una aplicación (también los rotados) · respaldar antes de tocar · cambiar una configuración con sudo · traer y llevar archivos con scp | `leer-logs` · `respaldo-antes` · `editar-config` · `traer-y-llevar` |
| 3 · sudo con cuidado | se abre con las lecciones sudoers y visudo del Aula | (en preparación) |
| 4–8 | usuarios y grupos · procesos y servicios · paquetes · red · tareas programadas | se escriben a medida que llegás a esas lecciones |

## Para desarrollar

Mirá `CLAUDE.md`: las reglas, el contrato de un reto y cómo se prueba.
