
#!/usr/bin/env bash

set -Eeuo pipefail

# ============================================================
# POP!_OS 26.04 - COMPLETE WORKSTATION SETUP
#
# SYSTEM:
#   apt update + upgrade
#
# NVIDIA:
#   nvidia-driver-580
#
# APPLICATIONS:
#   Discord, Steam, qBittorrent, WineHQ Stable
#   VS Code, Kitty, Fish, Lutris
#   Sober, Spotify, wl-clipboard
#
# AI:
#   Ollama
#   qwen2.5:3b
#   moondream:latest
#   AntiGravity
#
# PYTHON:
#   Python 3.14
#   python-is-python3
#   python3-pip
#   python3.14-venv
#   uv
#   yt-dlp
#
# DOTFILES:
#   ~/.config/fish
#   ~/.config/kitty
#
# SHELL:
#   Fish (default)
#
# PROJECTS:
#   ~/Projects/betty
#
# CLEANUP:
#   Remove .dotfiles after copying
#   Remove installer temporary downloads
# ============================================================

# ---------------- CONFIGURATION ----------------

NVIDIA_PACKAGE="nvidia-driver-580"

DOTFILES_REPO="https://github.com/lucasjkofcc/.dotfiles.git"
BETTY_REPO="https://github.com/lucasjkofcc/betty.git"

DOWNLOADS_DIR="$HOME/Downloads"
DOTFILES_DIR="$DOWNLOADS_DIR/.dotfiles"
TEMP_DIR="$DOWNLOADS_DIR/.popos-setup-tmp"

PROJECTS_DIR="$HOME/Projects"
BETTY_DIR="$PROJECTS_DIR/betty"

MODELS=(
    "qwen2.5:3b"
    "moondream:latest"
)

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BLUE='\033[0;34m'
NC='\033[0m'

info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

warn() {
    echo -e "${YELLOW}[AVISO]${NC} $1"
}

error() {
    echo -e "${RED}[ERRO]${NC} $1"
    exit 1
}

section() {
    echo
    echo -e "${BLUE}================================================${NC}"
    echo -e "${BLUE} $1${NC}"
    echo -e "${BLUE}================================================${NC}"
}

trap 'error "Falha na linha $LINENO. Consulte a mensagem anterior."' ERR

# ---------------- INITIAL CHECKS ----------------

section "VERIFICAÇÕES INICIAIS"

if [[ "$EUID" -eq 0 ]]; then
    error "Execute como usuário normal, sem sudo."
fi

if [[ ! -f /etc/os-release ]]; then
    error "Sistema operacional não identificado."
fi

source /etc/os-release

if [[ "$ID" != "pop" || "$VERSION_ID" != "26.04" ]]; then
    error "Este script requer Pop!_OS 26.04."
fi

if [[ "$(uname -m)" != "x86_64" ]]; then
    error "Arquitetura x86_64 necessária."
fi

info "Pop!_OS 26.04 detectado."
info "Usuário: $USER"
info "HOME: $HOME"

# ---------------- SYSTEM UPDATE ----------------

section "ATUALIZANDO O SISTEMA"

sudo apt update -y
sudo apt upgrade -y

info "Sistema atualizado."

# ---------------- BASE DEPENDENCIES ----------------

section "DEPENDÊNCIAS"

sudo apt install -y \
    curl \
    wget \
    ca-certificates \
    gnupg \
    gpg \
    lsb-release \
    software-properties-common \
    build-essential \
    git \
    unzip \
    zip \
    pciutils \
    dkms \
    python3 \
    python3-pip \
    python-is-python3

# ---------------- PYTHON 3.14 ----------------

section "PYTHON 3.14"

if apt-cache show python3.14 >/dev/null 2>&1; then

    sudo apt install -y \
        python3.14 \
        python3.14-venv

    info "Python 3.14 instalado."

else
    warn "Python 3.14 não disponível nos repositórios."
    warn "Mantendo Python padrão do sistema."
fi

python --version
python3 -m pip --version

# ---------------- NVIDIA DRIVER 580 ----------------

section "NVIDIA DRIVER 580"

if lspci -nn | grep -qi '10de:'; then

    if ! apt-cache show "$NVIDIA_PACKAGE" >/dev/null 2>&1; then
        error "Pacote $NVIDIA_PACKAGE não encontrado."
    fi

    sudo apt install -y "$NVIDIA_PACKAGE"

    info "NVIDIA Driver 580 instalado."

else
    warn "GPU NVIDIA não detectada. Pulando instalação."
fi

# ---------------- UV ----------------

section "UV PYTHON MANAGER"

curl -LsSf https://astral.sh/uv/install.sh \
    -o /tmp/uv-install.sh

sh /tmp/uv-install.sh

rm -f /tmp/uv-install.sh

export PATH="$HOME/.local/bin:$HOME/.cargo/bin:$PATH"

if ! command -v uv >/dev/null 2>&1; then
    error "uv não encontrado."
fi

uv --version

# ---------------- YT-DLP ----------------

section "YT-DLP"

if uv tool list | grep -q '^yt-dlp '; then
    info "yt-dlp já instalado."
else
    uv tool install yt-dlp
fi

# ---------------- DISCORD ----------------

section "DISCORD"

mkdir -p "$TEMP_DIR"

wget -q \
    "https://discord.com/api/download?platform=linux&format=deb" \
    -O "$TEMP_DIR/discord.deb"

sudo apt install -y "$TEMP_DIR/discord.deb"

info "Discord instalado."

# ---------------- STEAM ----------------

section "STEAM"

sudo dpkg --add-architecture i386

sudo apt update -y

if apt-cache show steam >/dev/null 2>&1; then

    sudo apt install -y steam

elif apt-cache show steam-installer >/dev/null 2>&1; then

    sudo apt install -y steam-installer

else

    warn "Steam não encontrado nos repositórios."
fi

info "Steam processado."

# ---------------- QBITTORRENT ----------------

section "QBITTORRENT"

sudo apt install -y qbittorrent

info "qBittorrent instalado."

# ---------------- WL-CLIPBOARD ----------------
section "WL-CLIPBOARD"
sudo apt install wl-clipboard
info "wl-clipboard instalado."
# ---------------- WINEHQ STABLE ----------------

section "WINEHQ STABLE"

sudo mkdir -pm755 /etc/apt/keyrings

wget -O - https://dl.winehq.org/wine-builds/winehq.key \
    | sudo gpg --dearmor --yes \
        -o /etc/apt/keyrings/winehq-archive.key

sudo chmod 644 /etc/apt/keyrings/winehq-archive.key

sudo wget -NP /etc/apt/sources.list.d/ \
    https://dl.winehq.org/wine-builds/ubuntu/dists/resolute/winehq-resolute.sources

sudo apt update

sudo apt install --install-recommends winehq-stable -y

info "WineHQ Stable instalado."

# ---------------- VISUAL STUDIO CODE ----------------

section "VISUAL STUDIO CODE"

sudo install -d -m 0755 /etc/apt/keyrings

curl -fsSL \
    https://packages.microsoft.com/keys/microsoft.asc \
    | sudo gpg --dearmor --yes \
        -o /etc/apt/keyrings/microsoft.gpg

sudo chmod 644 /etc/apt/keyrings/microsoft.gpg

ARCH=$(dpkg --print-architecture)

echo "Types: deb
URIs: https://packages.microsoft.com/repos/code
Suites: stable
Components: main
Architectures: ${ARCH}
Signed-By: /etc/apt/keyrings/microsoft.gpg" \
    | sudo tee /etc/apt/sources.list.d/vscode.sources >/dev/null

sudo apt update -y
sudo apt install -y code

info "Visual Studio Code instalado."

# ---------------- KITTY + FISH ----------------

section "KITTY E FISH"

sudo apt install -y kitty fish

info "Kitty: $(kitty --version)"
info "Fish: $(fish --version)"

# ---------------- DOTFILES CLONE ----------------

section "CLONANDO DOTFILES"

mkdir -p "$DOWNLOADS_DIR"
mkdir -p "$HOME/.config"

if [[ -d "$DOTFILES_DIR/.git" ]]; then

    info "Dotfiles já clonado. Mantendo versão local."

else

    if [[ -e "$DOTFILES_DIR" ]]; then
        error "$DOTFILES_DIR existe e não é um repositório Git."
    fi

    git clone "$DOTFILES_REPO" "$DOTFILES_DIR"

fi

# ---------------- COPY FISH CONFIG ----------------

section "CONFIGURANDO FISH"

if [[ ! -d "$DOTFILES_DIR/fish" ]]; then
    error "Pasta fish não encontrada no dotfiles."
fi

mkdir -p "$HOME/.config/fish"

cp -a \
    "$DOTFILES_DIR/fish/." \
    "$HOME/.config/fish/"

info "Configuração Fish copiada."

# ---------------- COPY KITTY CONFIG ----------------

section "CONFIGURANDO KITTY"

if [[ ! -d "$DOTFILES_DIR/kitty" ]]; then
    error "Pasta kitty não encontrada no dotfiles."
fi

mkdir -p "$HOME/.config/kitty"

cp -a \
    "$DOTFILES_DIR/kitty/." \
    "$HOME/.config/kitty/"

info "Configuração Kitty copiada."

# ---------------- SET FISH AS DEFAULT SHELL ----------------

section "DEFININDO FISH COMO SHELL PADRÃO"

FISH_PATH="$(command -v fish)"

if [[ -z "$FISH_PATH" ]]; then
    error "Fish não encontrado."
fi

if ! grep -Fxq "$FISH_PATH" /etc/shells; then
    echo "$FISH_PATH" | sudo tee -a /etc/shells >/dev/null
fi

CURRENT_SHELL="$(getent passwd "$USER" | cut -d: -f7)"

if [[ "$CURRENT_SHELL" != "$FISH_PATH" ]]; then
    sudo chsh -s "$FISH_PATH" "$USER"
    info "Fish definido como shell padrão."
else
    info "Fish já é o shell padrão."
fi

info "Shell: $FISH_PATH"

# ---------------- OLLAMA ----------------

section "OLLAMA"

curl -fsSL https://ollama.com/install.sh \
    -o /tmp/ollama-install.sh

sh /tmp/ollama-install.sh

rm -f /tmp/ollama-install.sh

sudo systemctl enable ollama
sudo systemctl restart ollama

info "Aguardando Ollama iniciar..."

OLLAMA_READY=false

for i in {1..30}; do

    if ollama list >/dev/null 2>&1; then
        OLLAMA_READY=true
        break
    fi

    sleep 2

done

if [[ "$OLLAMA_READY" != true ]]; then
    error "Ollama não iniciou corretamente."
fi

info "Ollama funcionando."

# ---------------- OLLAMA MODELS ----------------

section "BAIXANDO MODELOS DE IA"

for MODEL in "${MODELS[@]}"; do

    info "Baixando modelo: $MODEL"

    ollama pull "$MODEL"

done

info "Modelos instalados."

# ---------------- ANTIGRAVITY ----------------
section "AntiGravity"
curl -fsSL https://antigravity.google/cli/install.sh | bash
info "AntiGravity instalado."

# ---------------- LUTRIS ----------------

section "LUTRIS"

if apt-cache show lutris >/dev/null 2>&1; then

    sudo apt install -y lutris

else

    warn "Lutris não encontrado no APT."

    sudo apt install -y flatpak

    flatpak remote-add --if-not-exists \
        flathub \
        https://flathub.org/repo/flathub.flatpakrepo

    flatpak install -y flathub net.lutris.Lutris

fi

# ---------------- FLATPAK ----------------

section "CONFIGURANDO FLATPAK E FLATHUB"

sudo apt install -y flatpak

flatpak remote-add --if-not-exists \
    flathub \
    https://dl.flathub.org/repo/flathub.flatpakrepo

# ---------------- SOBER ----------------

section "SOBER"

flatpak install -y flathub org.vinegarhq.Sober

info "Sober instalado."

# ---------------- SPOTIFY ----------------

section "SPOTIFY"

flatpak install -y flathub com.spotify.Client

info "Spotify instalado."

# ---------------- PROJECTS ----------------

section "CRIANDO PROJECTS"

mkdir -p "$PROJECTS_DIR"

info "Diretório criado: $PROJECTS_DIR"

# ---------------- BETTY CLONE ----------------

section "CLONANDO BETTY"

if [[ -d "$BETTY_DIR/.git" ]]; then

    info "Betty já existe. Mantendo repositório local."

else

    if [[ -e "$BETTY_DIR" ]]; then
        error "$BETTY_DIR existe, mas não é um repositório Git."
    fi

    git clone "$BETTY_REPO" "$BETTY_DIR"

fi

# ---------------- UV SYNC ----------------

section "UV SYNC - BETTY"

cd "$BETTY_DIR"

if [[ ! -f pyproject.toml ]]; then
    error "pyproject.toml não encontrado em $BETTY_DIR."
fi

uv sync

info "uv sync concluído."

# ---------------- REMOVE DEFAULT HOME FOLDERS ----------------

section "REMOVENDO PASTAS PADRÃO"

DEFAULT_DIRS=(
    "Templates"
    "Public"
    "Music"
    "Desktop"
)

for DIR in "${DEFAULT_DIRS[@]}"; do

    TARGET="$HOME/$DIR"

    if [[ -d "$TARGET" ]]; then

        if rmdir "$TARGET" 2>/dev/null; then
            info "Removida: $TARGET"
        else
            warn "Pasta não vazia. Preservando: $TARGET"
        fi

    else

        info "Não existe: $TARGET"

    fi

done

# ---------------- DOTFILES CLEANUP ----------------

section "REMOVENDO DOTFILES"

if [[ -d "$DOTFILES_DIR/fish" &&
      -d "$DOTFILES_DIR/kitty" &&
      -d "$HOME/.config/fish" &&
      -d "$HOME/.config/kitty" ]]; then

    rm -rf -- "$DOTFILES_DIR"

    info "Repositório .dotfiles removido."

else

    error "Não foi possível confirmar a cópia das configurações."

fi

# ---------------- DOWNLOADS CLEANUP ----------------

section "LIMPANDO DOWNLOADS DO INSTALADOR"

if [[ -d "$TEMP_DIR" ]]; then
    rm -rf -- "$TEMP_DIR"
    info "Arquivos temporários removidos."
fi

info "Downloads pessoais preservados."

# ---------------- SYSTEM CLEANUP ----------------

section "LIMPEZA DO SISTEMA"

sudo apt autoremove -y
sudo apt autoclean
sudo apt clean

# ---------------- FINAL SUMMARY ----------------

section "INSTALAÇÃO FINALIZADA"

echo
echo "=============== VERSÕES ==============="

echo
echo "PYTHON:"
python --version

echo
echo "UV:"
uv --version

echo
echo "YT-DLP:"
yt-dlp --version

echo
echo "FISH:"
fish --version

echo
echo "KITTY:"
kitty --version

echo
echo "WINE:"
wine --version || true

echo
echo "OLLAMA:"
ollama --version

echo
echo "QBITTORRENT:"
qbittorrent --version || true

echo
echo "VS CODE:"
code --version | head -n 1

echo
echo "=============== MODELOS ==============="

ollama list

echo
echo "=============== FLATPAK ==============="

flatpak list --app

echo
echo "=============== SHELL PADRÃO ==============="

getent passwd "$USER" | cut -d: -f7

echo
echo "=============== CONFIGURAÇÕES ==============="

echo "Fish: $HOME/.config/fish"
echo "Kitty: $HOME/.config/kitty"

echo
echo "=============== PROJETOS ==============="

echo "Projects: $PROJECTS_DIR"
echo "Betty: $BETTY_DIR"

echo
echo "=============== DOTFILES ==============="

if [[ ! -e "$DOTFILES_DIR" ]]; then
    echo "Dotfiles removido: SIM"
else
    echo "Dotfiles removido: NÃO"
fi

echo
echo "=============== SERVIÇOS ==============="

systemctl is-enabled ollama || true
# ---------------- WINE CONFIGURATION ----------------

section "CONFIGURANDO WINE"

if ! command -v wine >/dev/null 2>&1; then
    error "Wine não encontrado."
fi

if ! command -v winecfg >/dev/null 2>&1; then
    error "winecfg não encontrado."
fi

# Alias permanente no Fish
fish -c 'alias -s wine "wine"'

info "Alias permanente wine configurado."

# Configuração inicial
info "Executando winecfg..."

winecfg

info "Wine configurado."
echo
echo "================================================"
echo "          INSTALAÇÃO CONCLUÍDA!"
echo "================================================"

warn "Reinicie o computador para carregar o driver NVIDIA e iniciar a sessão Fish."

echo
echo "Após reiniciar:"
echo
echo "  echo \$SHELL"
echo "  nvidia-smi"
echo "  wine --version"
echo "  ollama list"
echo "  ollama run qwen2.5:3b"
echo "  flatpak list --app"
echo "  cd ~/Projects/betty"
echo "  uv run python --version"
echo
echo "================================================"

