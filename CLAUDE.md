# CLAUDE.md · lab-server · Tu primer trabajo en un servidor

Laboratorio para **agarrar soltura en un servidor Linux**, con retos que van de lo simple a lo complejo. El operador es abogado y va hacia un puesto GRC. Viene de aprender comandos en `D:\Lab-linux-bidimension` (Aula, Desafíos, Gimnasio y Despacho), pero todavía no se siente cómodo **adentro** de un servidor. Este lab cubre ese hueco, antes de La guardia (`D:\Linux-lab-on`, incidentes) y del Despacho (auditar).

La historia: es el admin junior de la **Cooperativa El Telar** (inventada). Marta, la jefa de sistemas, le pide tareas. Claude es **el mentor**, a través de la skill `/mentor`. Idioma: español rioplatense, voseo.

## Reglas inviolables

1. **El operador resuelve.** Claude nunca cambia el servidor del operador (`srv`): ni `lxc exec` que escriba, ni `resolver_*`/`mutante_*` fuera de `pruebas/`. Nunca le tipea contraseñas ni usa sudo por él.
2. **El motor es la fuente de verdad.** `progreso/server.json` solo lo escribe `bin/server`.
3. **Cero spoilers** con un reto abierto en modo libre o repaso. Las pistas salen de `server pista`.
4. **Cada cambio en un reto** se valida en la VM con `pruebas/retos.sh <id> 3` y `pruebas/motor.sh`, sobre el servidor de pruebas `srv-qa`. Nunca sobre `srv`.
5. **Explicar cada comando y bandera** que aparezca en una guía o una pista, con a lo sumo 5 cosas nuevas por reto.

## Mapa

| Ruta | Qué es |
| :-- | :-- |
| `bin/server` | el motor (bash + jq): mapa, empezar, misión, guía, acceso, responder, check, pista, reiniciar, solución, siguiente, repaso, dm, historial, estado, salir, servidor |
| `motor/lib.sh` | azar determinístico, `man_opcion`/`man_extracto`, `pass`/`fail`/`check_*`, `en_srv`, `srv_archivo`, `srv_nombre`, `resp_eq`/`resp_num`/`resp_conjunto`, `lxcn` |
| `retos/<id>.sh` · `retos/orden.txt` | los retos y su orden (`@N Título` abre el módulo N) |
| `progreso/server.json` | retos hechos por modo, reto en curso, historial (se versiona) |
| `pruebas/retos.sh` · `pruebas/motor.sh` | control de calidad (en la VM, sobre `srv-qa`) |
| `lab/server.sh` · `lab/destino.conf` | puente Windows → VM (destino.conf no se versiona; hay `.ejemplo`) |
| `install.sh` | lanzador `server`, `~/telar`, e `Include ~/.lab-server/ssh_config` en `~/.ssh/config` (el atajo `ssh srv`) |
| `.claude/skills/mentor/` | el mentor |

## El servidor

Es un contenedor LXD (`srv`; las pruebas usan `srv-qa`) con Ubuntu 26.04, en la VM del operador (Lab-bidimension, `feeder`). La primera vez, `srv_base` lo crea y lo deja así:

- la cuenta `alumno`, con contraseña `alumno` y grupos `sudo` y `adm`;
- SSH con contraseña habilitado;
- zona horaria de Argentina;
- el registro de comandos en `~/.historial-lab`, en el `.bashrc` de alumno y de root;
- el motd de la cooperativa.

Con todo eso saca el snapshot `limpio`. Cada reto **restaura `limpio`** y corre su `preparar`. `server reiniciar` hace lo mismo con la misma semilla.

**Ojo:** `lxc snapshot` y `lxc launch` leen stdin cuando no hay terminal, y por SSH se cuelgan. Toda llamada a `lxc` que no necesite stdin va por `lxcn`.

## Contrato de un reto (`retos/<id>.sh`)

**Metadatos:**
- `RETO_ID`, `RETO_TITULO`, `RETO_MODULO`, `RETO_MINUTOS`, `RETO_NUEVO`;
- `RETO_REQUIERE`: lecciones del Aula que lo abren; vacío = abierto;
- `RETO_SOLO_GUIADO=1`: solo para el pantallazo.

| Pieza | Regla |
| :-- | :-- |
| `plan` | Usa `NIVEL` (0 guiado · 1 libre · 2 repaso) y el `RANDOM` sembrado. Es el **único** lugar con `rnd`/`elegir`/`barajar`/`tomar`, nunca dentro de `$(…)`. Define `OBJ_TXT[n]`, `OBJ_TIPO[n]` (`pregunta`/`tarea`), `PISTA1[n]`, `PISTA2[n]`, `SOL[n]` y `VARIANTE`. No toca el servidor. |
| `preparar` | Arma el escenario en el servidor (`srv_nombre`, `en_srv`, `srv_archivo`) y, si hace falta, en la VM (`$SRV_LOCAL`, solo los archivos del reto). |
| `historia` | La situación: qué pide Marta. Sin comandos. |
| `GUIA_TIT[k]` + `guia_k` | La guía por partes, con cada comando y bandera explicados. |
| `verificar_n` | Revisa el **estado final**, o la respuesta en `$RESP` (`resp_eq`, `resp_num`, `resp_conjunto`). Recién preparado tiene que fallar. Los mensajes no regalan la solución. |
| `pista3_n` | Opcional: el párrafo de man (`man_opcion` / `man_extracto`). |
| `resolver_n` · `mutante_n` | Para las pruebas. Las preguntas imprimen la respuesta. `resolver_n` tiene que funcionar aunque antes haya corrido el mutante. Para entrar por ssh y scp se usan `prueba_ssh` y `prueba_scp`. |
| `despues` · `preguntas` | El material del después, y 3 preguntas de "por qué". |

La dificultad sube con `NIVEL`: el 0 es la base y las trampas entran en los niveles 1 y 2. Un reto nuevo se suma a `retos/orden.txt`.

## Cómo se ejecuta

- **Claude (Windows, Git Bash):** `bash lab/server.sh <comando>` desde la raíz.
- **El operador (VM):** `server <comando>`, después de `bash install.sh`.
- **Pruebas (VM):** `bash pruebas/retos.sh [reto] [semillas]` y `bash pruebas/motor.sh`. Usan `srv-qa` y datos temporales. Mientras se desarrolla, se sube una copia a `~/lab-server-dev` (sin `.git`) y se prueba ahí.
- **Desplegar:** commit en Windows → `git bundle` → `git fetch` + `merge --ff-only` en `~/lab-server`. El operador publica en GitHub desde la VM.

## Plan

1. ✅ Motor, mentor, módulos 0 (pantallazo), 1 (orientarse) y 2 (trabajar sin romper).
2. Módulo 3, sudo con cuidado (`sudo -l`, `sudo -i` frente a `sudo`, `visudo`): cuando apruebe sudoers y visudo en el Aula.
3. Módulos 4 a 8 (usuarios y grupos, procesos y servicios, paquetes, red con dos servidores y llaves SSH, cron): cada uno cuando apruebe sus lecciones.
4. Un "día completo" que combine módulos: el puente a La guardia.

## Convenciones

- Los `.sh` en LF y UTF-8 sin BOM. No uses `Set-Content`/`Out-File` de PowerShell 5.1.
- No hagas commits por tu cuenta salvo que el operador lo pida. Al cerrar una sesión de retos, sugerí versionar `progreso/`.
- Los datos personales (IP de la VM, cuentas reales) van en `lab/destino.conf`, que no se versiona.
