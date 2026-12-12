#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
AGENTS_DIR="$HOME/Library/LaunchAgents"

# Defaults
BIN_NAME="humantyper"
INSTALL_DIR="/usr/local/bin"
PORT="8765"
LAYOUT="auto"
INSTALL_SERVICE=""
UNINSTALL=0
NON_INTERACTIVE=0

# Terminal styling (disabled when not a TTY)
if [[ -t 1 ]]; then
  BOLD=$'\033[1m'
  DIM=$'\033[2m'
  BLUE=$'\033[38;5;75m'
  GREEN=$'\033[38;5;78m'
  YELLOW=$'\033[38;5;221m'
  RED=$'\033[38;5;203m'
  RESET=$'\033[0m'
else
  BOLD="" DIM="" BLUE="" GREEN="" YELLOW="" RED="" RESET=""
fi

print_help() {
  cat <<EOF
HumanTyper Installer & Customizer

Build HumanTyper in release mode and install it with a custom binary name,
target directory, and optional macOS LaunchAgent background service — without
modifying tracked source files.

USAGE:
  ./scripts/install.sh                       Interactive setup wizard
  ./scripts/install.sh [options] --yes       Non-interactive install
  ./scripts/install.sh --uninstall [options] Remove installed binary & service

OPTIONS:
  --name <name>           Installed CLI / process name (default: humantyper)
  --prefix <dir>          Install directory (default: /usr/local/bin)
  --port <port>           Server port when --service is enabled (default: 8765)
  --layout <kind>         Default layout: auto | us | tr-q | uk | de (default: auto)
  --service               Install & start macOS LaunchAgent background server
  --no-service            Install CLI binary only (no LaunchAgent)
  --uninstall             Stop service (if present) and remove binary + plist
  -y, --yes               Skip interactive prompts and use flags/defaults
  -h, --help              Show this help message

EXAMPLES:
  # Interactive wizard
  ./scripts/install.sh

  # Install as 'ht' into ~/.local/bin with no background service
  ./scripts/install.sh --name ht --prefix "\$HOME/.local/bin" --no-service --yes

  # Install as 'mytyper' into /usr/local/bin with LaunchAgent on port 8765
  ./scripts/install.sh --name mytyper --prefix /usr/local/bin --service --port 8765 --yes

  # Uninstall
  ./scripts/install.sh --uninstall --name mytyper --prefix /usr/local/bin --yes
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --name)        BIN_NAME="${2:-}"; shift 2 ;;
    --prefix)      INSTALL_DIR="${2:-}"; shift 2 ;;
    --port)        PORT="${2:-}"; shift 2 ;;
    --layout)      LAYOUT="${2:-}"; shift 2 ;;
    --service)     INSTALL_SERVICE="yes"; shift ;;
    --no-service)  INSTALL_SERVICE="no"; shift ;;
    --uninstall)   UNINSTALL=1; shift ;;
    -y|--yes)      NON_INTERACTIVE=1; shift ;;
    -h|--help)     print_help; exit 0 ;;
    *)
      echo "${RED}Error:${RESET} Unknown option '$1'. Run '$0 --help' for usage." >&2
      exit 1
      ;;
  esac
done

expand_path() {
  local p="$1"
  if [[ "$p" == "~"* ]]; then
    p="${HOME}${p#\~}"
  fi
  echo "${p%/}"
}

validate_inputs() {
  if [[ ! "$BIN_NAME" =~ ^[a-zA-Z0-9._-]+$ ]]; then
    echo "${RED}Error:${RESET} Invalid binary name '$BIN_NAME' (allowed: letters, digits, ., _, -)." >&2
    exit 1
  fi
  if [[ ! "$PORT" =~ ^[0-9]+$ ]] || (( PORT < 1 || PORT > 65535 )); then
    echo "${RED}Error:${RESET} Invalid port '$PORT' (expected 1..65535)." >&2
    exit 1
  fi
  case "$LAYOUT" in
    auto|us|tr-q|uk|de) ;;
    *)
      echo "${RED}Error:${RESET} Invalid layout '$LAYOUT' (expected: auto, us, tr-q, uk, de)." >&2
      exit 1
      ;;
  esac
  INSTALL_DIR="$(expand_path "$INSTALL_DIR")"
}

# Interactive prompts when not using --yes
if [[ "$NON_INTERACTIVE" -eq 0 ]]; then
  echo ""
  echo "${BOLD}${BLUE}HumanTyper — Installer & Customizer${RESET}"
  echo "${DIM}Press Enter to accept default values shown in brackets.${RESET}"
  echo ""

  read -r -p "Binary / CLI name [${BIN_NAME}]: " input_name
  [[ -n "$input_name" ]] && BIN_NAME="$input_name"

  if [[ "$UNINSTALL" -eq 0 ]]; then
    echo ""
    echo "Install directory:"
    echo "  1) /usr/local/bin        ${DIM}(system-wide CLI tools)${RESET}"
    echo "  2) $HOME/.local/bin      ${DIM}(user-local, no sudo)${RESET}"
    echo "  3) /opt/homebrew/bin     ${DIM}(Homebrew on Apple Silicon)${RESET}"
    echo "  4) Custom path"
    read -r -p "Choose [1-4, default 1]: " dir_choice
    case "${dir_choice:-1}" in
      1) INSTALL_DIR="/usr/local/bin" ;;
      2) INSTALL_DIR="$HOME/.local/bin" ;;
      3) INSTALL_DIR="/opt/homebrew/bin" ;;
      4)
        read -r -p "Enter custom directory path: " custom_dir
        [[ -n "$custom_dir" ]] && INSTALL_DIR="$custom_dir"
        ;;
      *) INSTALL_DIR="/usr/local/bin" ;;
    esac

    if [[ -z "$INSTALL_SERVICE" ]]; then
      echo ""
      read -r -p "Install as macOS LaunchAgent background server? [y/N]: " svc_ans
      if [[ "$svc_ans" =~ ^[Yy]$ ]]; then
        INSTALL_SERVICE="yes"
      else
        INSTALL_SERVICE="no"
      fi
    fi

    if [[ "$INSTALL_SERVICE" == "yes" ]]; then
      read -r -p "Server port [${PORT}]: " input_port
      [[ -n "$input_port" ]] && PORT="$input_port"

      read -r -p "Default keyboard layout (auto/us/tr-q/uk/de) [${LAYOUT}]: " input_layout
      [[ -n "$input_layout" ]] && LAYOUT="$input_layout"
    fi
  else
    read -r -p "Installed directory [${INSTALL_DIR}]: " input_dir
    [[ -n "$input_dir" ]] && INSTALL_DIR="$input_dir"
  fi
fi

[[ -z "$INSTALL_SERVICE" ]] && INSTALL_SERVICE="no"
validate_inputs

TARGET_BIN="${INSTALL_DIR}/${BIN_NAME}"
PLIST_LABEL="com.humantyper.${BIN_NAME}"
PLIST_PATH="${AGENTS_DIR}/${PLIST_LABEL}.plist"
UID_NUM="$(id -u)"

# --- Uninstall Flow ---
if [[ "$UNINSTALL" -eq 1 ]]; then
  echo ""
  echo "${BOLD}Uninstalling:${RESET}"
  echo "  Binary : ${TARGET_BIN}"
  echo "  Service: ${PLIST_PATH}"
  if [[ "$NON_INTERACTIVE" -eq 0 ]]; then
    read -r -p "Proceed with uninstall? [y/N]: " confirm
    [[ "$confirm" =~ ^[Yy]$ ]] || { echo "Cancelled."; exit 0; }
  fi

  if [[ -f "$PLIST_PATH" ]]; then
    launchctl bootout "gui/${UID_NUM}" "$PLIST_PATH" 2>/dev/null || true
    rm -f "$PLIST_PATH"
    echo "${GREEN}✓${RESET} Stopped and removed LaunchAgent (${PLIST_LABEL})"
  fi

  if [[ -f "$TARGET_BIN" ]]; then
    if [[ -w "$INSTALL_DIR" ]]; then
      rm -f "$TARGET_BIN"
    else
      sudo rm -f "$TARGET_BIN"
    fi
    echo "${GREEN}✓${RESET} Removed ${TARGET_BIN}"
  else
    echo "${DIM}Binary not found at ${TARGET_BIN}${RESET}"
  fi

  echo "${GREEN}Uninstall complete.${RESET}"
  exit 0
fi

# --- Summary & Confirmation ---
echo ""
echo "${BOLD}Installation Summary${RESET}"
echo "  Binary name  : ${BLUE}${BIN_NAME}${RESET}"
echo "  Install path : ${BLUE}${TARGET_BIN}${RESET}"
echo "  LaunchAgent  : ${BLUE}${INSTALL_SERVICE}${RESET}"
if [[ "$INSTALL_SERVICE" == "yes" ]]; then
  echo "  Service label: ${DIM}${PLIST_LABEL}${RESET}"
  echo "  Port / Layout: ${PORT} / ${LAYOUT}"
fi
echo ""

if [[ "$NON_INTERACTIVE" -eq 0 ]]; then
  read -r -p "Continue? [Y/n]: " confirm
  [[ -z "$confirm" || "$confirm" =~ ^[Yy]$ ]] || { echo "Cancelled."; exit 0; }
fi

# 1. Build release binary
echo ""
echo "${BOLD}[1/3]${RESET} Building release binary..."
cd "$REPO_DIR"
swift build -c release

BUILT_BIN="${REPO_DIR}/.build/release/humantyper"
if [[ ! -x "$BUILT_BIN" ]]; then
  echo "${RED}Error:${RESET} Expected built binary at ${BUILT_BIN}" >&2
  exit 1
fi

# 2. Install binary to target path
echo "${BOLD}[2/3]${RESET} Installing to ${TARGET_BIN}..."
if [[ ! -d "$INSTALL_DIR" ]]; then
  if mkdir -p "$INSTALL_DIR" 2>/dev/null; then
    :
  else
    sudo mkdir -p "$INSTALL_DIR"
  fi
fi

if [[ -w "$INSTALL_DIR" ]]; then
  cp "$BUILT_BIN" "$TARGET_BIN"
  chmod +x "$TARGET_BIN"
else
  echo "${YELLOW}Note:${RESET} ${INSTALL_DIR} requires sudo permission for installation."
  sudo cp "$BUILT_BIN" "$TARGET_BIN"
  sudo chmod +x "$TARGET_BIN"
fi
echo "${GREEN}✓${RESET} Installed ${TARGET_BIN}"

# 3. Optional LaunchAgent setup
if [[ "$INSTALL_SERVICE" == "yes" ]]; then
  echo "${BOLD}[3/3]${RESET} Configuring LaunchAgent (${PLIST_LABEL})..."
  mkdir -p "$AGENTS_DIR"

  PROGRAM_ARGS="        <string>${TARGET_BIN}</string>"
  if [[ "$PORT" != "8765" || "$LAYOUT" != "auto" ]]; then
    PROGRAM_ARGS="${PROGRAM_ARGS}
        <string>serve</string>"
    if [[ "$PORT" != "8765" ]]; then
      PROGRAM_ARGS="${PROGRAM_ARGS}
        <string>--port</string>
        <string>${PORT}</string>"
    fi
    if [[ "$LAYOUT" != "auto" ]]; then
      PROGRAM_ARGS="${PROGRAM_ARGS}
        <string>--layout</string>
        <string>${LAYOUT}</string>"
    fi
  fi

  cat > "$PLIST_PATH" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>${PLIST_LABEL}</string>
    <key>ProgramArguments</key>
    <array>
${PROGRAM_ARGS}
    </array>
    <key>RunAtLoad</key>
    <true/>
    <key>KeepAlive</key>
    <true/>
    <key>StandardOutPath</key>
    <string>/tmp/${BIN_NAME}.out.log</string>
    <key>StandardErrorPath</key>
    <string>/tmp/${BIN_NAME}.err.log</string>
</dict>
</plist>
EOF

  plutil -lint "$PLIST_PATH" >/dev/null
  launchctl bootout "gui/${UID_NUM}" "$PLIST_PATH" 2>/dev/null || true
  sleep 0.3
  launchctl bootstrap "gui/${UID_NUM}" "$PLIST_PATH"
  sleep 0.7

  STATUS_JSON="$(curl -s "http://127.0.0.1:${PORT}/api/status" || true)"
  echo "${GREEN}✓${RESET} LaunchAgent running (${PLIST_LABEL})"
  if [[ -n "$STATUS_JSON" ]]; then
    echo "${DIM}  /api/status: ${STATUS_JSON}${RESET}"
  fi
else
  echo "${BOLD}[3/3]${RESET} Skipping LaunchAgent (CLI-only install)."
fi

# Post-install guidance
echo ""
echo "${GREEN}${BOLD}Done!${RESET}"
if [[ ":${PATH}:" != *":${INSTALL_DIR}:"* ]]; then
  echo "${YELLOW}Tip:${RESET} Add ${INSTALL_DIR} to your PATH:"
  echo "  export PATH=\"${INSTALL_DIR}:\$PATH\""
fi
echo ""
echo "Next steps:"
echo "  1. Grant macOS Accessibility permission:"
echo "     ${TARGET_BIN} --open-settings"
if [[ "$INSTALL_SERVICE" == "yes" ]]; then
  echo "  2. Open Web Studio:"
  echo "     http://localhost:${PORT}"
else
  echo "  2. Launch Web Studio & Calibration UI:"
  echo "     ${BIN_NAME} serve --port ${PORT}"
fi
echo "  3. Uninstall anytime:"
echo "     ./scripts/install.sh --uninstall --name ${BIN_NAME} --prefix \"${INSTALL_DIR}\""
