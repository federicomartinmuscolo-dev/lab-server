#!/usr/bin/env bash
# install.sh — prepara tu VM para lab-server. Se puede correr varias veces. Sin sudo.
#   bash install.sh
# Hace tres cosas:
#   1. crea el lanzador ~/.local/bin/server (apunta a este repo)
#   2. crea ~/telar (tu carpeta de trabajo en la VM: ahí llegan los archivos que traés del servidor)
#   3. agrega a ~/.ssh/config la línea que habilita el atajo "ssh srv" (el motor escribe la IP)
# El servidor (un contenedor LXD) se arma solo la primera vez que empezás un reto.
set -euo pipefail

RAIZ=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
echo "Repo: $RAIZ"

faltan=()
for c in jq lxc ssh scp man; do command -v "$c" >/dev/null || faltan+=("$c"); done
if (( ${#faltan[@]} )); then
    echo "Faltan programas: ${faltan[*]}"
    echo "  jq, ssh, man: sudo apt install jq openssh-client man-db"
    echo "  lxc (LXD):    sudo snap install lxd && sudo lxd init --auto && sudo usermod -aG lxd \$USER"
    exit 1
fi
lxc list >/dev/null 2>&1 || { echo "lxc no responde: ¿estás en el grupo lxd? (id; si no: sudo usermod -aG lxd \$USER y volvé a entrar)"; exit 1; }

mkdir -p "$HOME/.local/bin" "$HOME/telar" "$HOME/.lab-server"
printf '#!/usr/bin/env bash\nexec bash "%s/bin/server" "$@"\n' "$RAIZ" > "$HOME/.local/bin/server"
chmod +x "$HOME/.local/bin/server"
echo "✔ lanzador: ~/.local/bin/server"
echo "✔ carpeta de trabajo: ~/telar"

mkdir -p "$HOME/.ssh"; chmod 700 "$HOME/.ssh"
touch "$HOME/.ssh/config"; chmod 600 "$HOME/.ssh/config"
LINEA="Include $HOME/.lab-server/ssh_config"
if ! grep -qxF "$LINEA" "$HOME/.ssh/config"; then
    # al principio: un Include después de un "Host" quedaría adentro de ese bloque
    { echo "# lab-server: el atajo ssh srv (lo agregó install.sh)"; echo "$LINEA"; echo; cat "$HOME/.ssh/config"; } > "$HOME/.ssh/config.tmp"
    cat "$HOME/.ssh/config.tmp" > "$HOME/.ssh/config"; rm -f "$HOME/.ssh/config.tmp"
    echo "✔ ~/.ssh/config: atajo ssh srv"
fi

case ":$PATH:" in
    *":$HOME/.local/bin:"*) ;;
    *) echo "Aviso: ~/.local/bin no está en tu PATH; abrí una terminal nueva." ;;
esac
echo
echo "Listo. Probá:  server mapa   y después:  server empezar"
