#!/usr/bin/env bash
# Instala o ambiente Godot 4 + godot-mcp numa sessão de nuvem do Claude Code (Linux x86_64).
# Idempotente: pode ser executado várias vezes. Não altera arquivos do jogo.
#
# Uso:  sudo bash tools/godot-cloud/setup.sh          (ou como root)
# Variáveis opcionais: GODOT_VERSION (padrão 4.7.2), GODOT_PREFIX (padrão /opt/godot)
set -euo pipefail

GODOT_VERSION="${GODOT_VERSION:-4.7.2}"
GODOT_PREFIX="${GODOT_PREFIX:-/opt/godot}"
GODOT_DIR="$GODOT_PREFIX/$GODOT_VERSION"
GODOT_BIN="$GODOT_DIR/Godot_v${GODOT_VERSION}-stable_linux.x86_64"
WRAPPER=/usr/local/bin/godot
URL="https://github.com/godotengine/godot/releases/download/${GODOT_VERSION}-stable/Godot_v${GODOT_VERSION}-stable_linux.x86_64.zip"

log() { echo "[godot-setup] $*"; }

# 1) Dependências do sistema (unzip; bibliotecas mínimas usadas pelo binário do Godot)
need_pkgs=()
command -v unzip >/dev/null || need_pkgs+=(unzip)
command -v curl  >/dev/null || need_pkgs+=(curl)
ldconfig -p | grep -q libfontconfig.so.1 || need_pkgs+=(libfontconfig1)
if [ ${#need_pkgs[@]} -gt 0 ]; then
  log "instalando pacotes: ${need_pkgs[*]}"
  apt-get update -qq && DEBIAN_FRONTEND=noninteractive apt-get install -y -qq "${need_pkgs[@]}" >/dev/null
fi

# 2) Node.js >= 18
if ! command -v node >/dev/null || [ "$(node -p 'process.versions.node.split(".")[0]')" -lt 18 ]; then
  log "Node.js >= 18 não encontrado; instalando via apt"
  apt-get update -qq && DEBIAN_FRONTEND=noninteractive apt-get install -y -qq nodejs npm >/dev/null
fi
log "node $(node -v), npm $(npm -v)"

# 3) Godot (binário oficial, já suporta --headless)
if [ ! -x "$GODOT_BIN" ]; then
  log "baixando Godot $GODOT_VERSION"
  tmp="$(mktemp -d)"
  curl -fsSL --retry 4 -o "$tmp/godot.zip" "$URL"
  mkdir -p "$GODOT_DIR"
  unzip -q -o "$tmp/godot.zip" -d "$GODOT_DIR"
  chmod +x "$GODOT_BIN"
  rm -rf "$tmp"
fi

# 4) Wrapper: adiciona --headless automaticamente quando não há display (X11/Wayland).
#    Necessário porque o godot-mcp chama run_project/launch_editor sem --headless.
cat > "$WRAPPER" <<EOF
#!/usr/bin/env bash
# Wrapper gerado por tools/godot-cloud/setup.sh
REAL="$GODOT_BIN"
if [ -z "\${DISPLAY:-}" ] && [ -z "\${WAYLAND_DISPLAY:-}" ] && [ "\${GODOT_FORCE_DISPLAY:-0}" != "1" ]; then
  for a in "\$@"; do [ "\$a" = "--headless" ] && exec "\$REAL" "\$@"; done
  exec "\$REAL" --headless "\$@"
fi
exec "\$REAL" "\$@"
EOF
chmod +x "$WRAPPER"

# 5) GODOT_PATH para shells futuros
echo "export GODOT_PATH=$WRAPPER" > /etc/profile.d/godot.sh
for rc in /root/.bashrc "${HOME:-/root}/.bashrc"; do
  [ -f "$rc" ] && ! grep -q 'GODOT_PATH=' "$rc" && echo "export GODOT_PATH=$WRAPPER" >> "$rc"
done
export GODOT_PATH="$WRAPPER"

# 6) Pré-carrega o pacote do MCP no cache do npm (o .mcp.json usa npx)
log "pré-carregando @coding-solo/godot-mcp no cache do npx"
timeout 90 npx -y @coding-solo/godot-mcp </dev/null >/dev/null 2>&1 || true

log "Godot: $("$WRAPPER" --version 2>/dev/null | tail -1)"
log "GODOT_PATH=$GODOT_PATH"
log "concluído. Teste com: node tools/godot-cloud/mcp-smoke-test.mjs"
