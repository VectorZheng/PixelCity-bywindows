#!/bin/zsh
set -euo pipefail

SCRIPT_DIR="${0:A:h}"
PROJECT_DIR="${SCRIPT_DIR:h}"
SRC_DIR="$SCRIPT_DIR/macos-wallpaper"
BUILD_DIR="$PROJECT_DIR/.tools/macos"
DYLIB_PATH="$BUILD_DIR/libPixelCityWallpaper.dylib"

APP_SUPPORT="$HOME/Library/Application Support/PixelCity"
PID_FILE="$APP_SUPPORT/wallpaper.pid"
LOG_FILE="$HOME/Library/Logs/PixelCity-wallpaper.log"
LAUNCH_AGENT="$HOME/Library/LaunchAgents/com.pixelcity.wallpaper.plist"

SCENE_MODE="main"
SCREEN_INDEX="0"
DO_PROBE=0
DO_REBUILD=0
DO_DAEMON=0
DO_STOP=0
DO_INSTALL_AUTOSTART=0
DO_UNINSTALL_AUTOSTART=0
EXTRA_GODOT_ARGS=()

usage() {
  cat <<'EOF'
Usage: desktop-host-macos.sh [options] [-- <extra godot user args>]

Options:
  --scene <main|wallpaper>   Scene to run (default: main -> res://main.tscn)
  --screen <index>           Target display index (default: 0 = primary)
  --daemon                   Detach into background (survives Terminal close)
  --probe                    Verify environment, build dylib, and test attach
  --rebuild                  Force rebuild of libPixelCityWallpaper.dylib
  --stop                     Stop running wallpaper instance
  --install-autostart        Install LaunchAgent for login auto-start
  --uninstall-autostart      Remove LaunchAgent
  -h, --help                 Show this help
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --scene)
      SCENE_MODE="${2:?missing value for --scene}"
      shift 2
      ;;
    --screen)
      SCREEN_INDEX="${2:?missing value for --screen}"
      shift 2
      ;;
    --daemon)
      DO_DAEMON=1
      shift
      ;;
    --probe)
      DO_PROBE=1
      shift
      ;;
    --rebuild)
      DO_REBUILD=1
      shift
      ;;
    --stop)
      DO_STOP=1
      shift
      ;;
    --install-autostart)
      DO_INSTALL_AUTOSTART=1
      shift
      ;;
    --uninstall-autostart)
      DO_UNINSTALL_AUTOSTART=1
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    --)
      shift
      EXTRA_GODOT_ARGS+=("$@")
      break
      ;;
    *)
      EXTRA_GODOT_ARGS+=("$1")
      shift
      ;;
  esac
done

find_godot() {
  local candidates=(
    "${GODOT_BIN:-}"
    "$HOME/Applications/Godot.app/Contents/MacOS/Godot"
    "/Applications/Godot.app/Contents/MacOS/Godot"
  )
  for bin in "${candidates[@]}"; do
    if [[ -n "$bin" && -x "$bin" ]]; then
      echo "$bin"
      return 0
    fi
  done
  return 1
}

stop_existing() {
  if [[ -f "$PID_FILE" ]]; then
    local old_pid
    old_pid="$(cat "$PID_FILE" 2>/dev/null || true)"
    if [[ -n "$old_pid" ]] && kill -0 "$old_pid" 2>/dev/null; then
      kill "$old_pid" 2>/dev/null || true
      for _ in {1..20}; do
        kill -0 "$old_pid" 2>/dev/null || break
        sleep 0.1
      done
    fi
    rm -f "$PID_FILE"
  fi
}

build_dylib() {
  mkdir -p "$BUILD_DIR"
  local need_build="$DO_REBUILD"
  if [[ ! -f "$DYLIB_PATH" ]]; then
    need_build=1
  elif [[ "$SRC_DIR/WallpaperHost.swift" -nt "$DYLIB_PATH" || "$SRC_DIR/bootstrap.c" -nt "$DYLIB_PATH" ]]; then
    need_build=1
  fi

  if [[ "$need_build" -eq 0 ]]; then
    return 0
  fi

  echo "[desktop-host-macos] Building $DYLIB_PATH ..." >&2
  local obj_path="$BUILD_DIR/bootstrap.o"
  clang -c -O2 -fPIC "$SRC_DIR/bootstrap.c" -o "$obj_path"
  swiftc \
    -O \
    -emit-library \
    -parse-as-library \
    -module-name PixelCityWallpaper \
    "$SRC_DIR/WallpaperHost.swift" \
    "$obj_path" \
    -framework Cocoa \
    -framework CoreGraphics \
    -o "$DYLIB_PATH"
  codesign --force --sign - "$DYLIB_PATH" >/dev/null 2>&1 || true
  rm -f "$obj_path"
  echo "[desktop-host-macos] Build complete." >&2
}

install_autostart() {
  mkdir -p "${LAUNCH_AGENT:h}"
  cat > "$LAUNCH_AGENT" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key>
  <string>com.pixelcity.wallpaper</string>
  <key>ProgramArguments</key>
  <array>
    <string>/bin/zsh</string>
    <string>$SCRIPT_DIR/desktop-host-macos.sh</string>
    <string>--scene</string>
    <string>$SCENE_MODE</string>
    <string>--screen</string>
    <string>$SCREEN_INDEX</string>
  </array>
  <key>RunAtLoad</key>
  <true/>
  <key>KeepAlive</key>
  <dict>
    <key>SuccessfulExit</key>
    <false/>
  </dict>
  <key>StandardOutPath</key>
  <string>$LOG_FILE</string>
  <key>StandardErrorPath</key>
  <string>$LOG_FILE</string>
</dict>
</plist>
EOF
  launchctl bootout "gui/$(id -u)" "$LAUNCH_AGENT" 2>/dev/null || true
  launchctl bootstrap "gui/$(id -u)" "$LAUNCH_AGENT"
  echo "[desktop-host-macos] Installed & loaded LaunchAgent: $LAUNCH_AGENT"
}

uninstall_autostart() {
  launchctl bootout "gui/$(id -u)" "$LAUNCH_AGENT" 2>/dev/null || true
  rm -f "$LAUNCH_AGENT"
  echo "[desktop-host-macos] Removed LaunchAgent: $LAUNCH_AGENT"
}

if [[ "$DO_STOP" -eq 1 ]]; then
  stop_existing
  echo "[desktop-host-macos] Stopped."
  exit 0
fi

if [[ "$DO_UNINSTALL_AUTOSTART" -eq 1 ]]; then
  uninstall_autostart
  exit 0
fi

if [[ "$DO_INSTALL_AUTOSTART" -eq 1 ]]; then
  build_dylib
  install_autostart
  exit 0
fi

GODOT_EXEC="$(find_godot)" || {
  echo "[desktop-host-macos] ERROR: Godot 4.6 not found in ~/Applications/Godot.app or /Applications/Godot.app" >&2
  exit 2
}

build_dylib
mkdir -p "$APP_SUPPORT" "${LOG_FILE:h}"

if [[ "$SCENE_MODE" == "wallpaper" ]]; then
  SCENE_PATH="res://wallpaper/main.tscn"
  CONFIG_FILE="$APP_SUPPORT/display.cfg"
else
  SCENE_PATH="res://main.tscn"
  CONFIG_FILE="$APP_SUPPORT/preview-display.cfg"
fi

if [[ "$DO_PROBE" -eq 1 ]]; then
  echo "[desktop-host-macos] Probing Godot entitlements..."
  if codesign -d --entitlements - "$GODOT_EXEC" 2>&1 | grep -q "allow-dyld-environment-variables"; then
    echo "ENTITLEMENT_DYLD_INSERT_OK"
  else
    echo "ENTITLEMENT_DYLD_INSERT_MISSING" >&2
    exit 3
  fi
  echo "[desktop-host-macos] Launching probe attach..."
  probe_out="$(
    APPDATA="$HOME/Library/Application Support" \
    DYLD_INSERT_LIBRARIES="$DYLIB_PATH" \
    PIXEL_CITY_WALLPAPER_HOST=1 \
    PIXEL_CITY_WALLPAPER_PROBE=1 \
    PIXEL_CITY_SCENE="$SCENE_MODE" \
    PIXEL_CITY_SCREEN_INDEX="$SCREEN_INDEX" \
    PIXEL_CITY_CONFIG_FILE="$CONFIG_FILE" \
    "$GODOT_EXEC" \
      --path "$PROJECT_DIR" \
      --borderless \
      "$SCENE_PATH" \
      -- --wallpaper "${EXTRA_GODOT_ARGS[@]}" 2>&1 || true
  )"
  echo "$probe_out" | grep -E "PixelCityWallpaper|WALLPAPER_MACOS_PROBE" || true
  if echo "$probe_out" | grep -q "WALLPAPER_MACOS_PROBE_ATTACHED_OK"; then
    echo "WALLPAPER_MACOS_PROBE_PASSED"
    exit 0
  else
    echo "WALLPAPER_MACOS_PROBE_FAILED" >&2
    echo "$probe_out" | tail -n 30 >&2
    exit 4
  fi
fi

stop_existing

launch_cmd=(
  "$GODOT_EXEC"
  --path "$PROJECT_DIR"
  --borderless
  --log-file "$LOG_FILE"
  "$SCENE_PATH"
  -- --wallpaper "${EXTRA_GODOT_ARGS[@]}"
)

if [[ "$DO_DAEMON" -eq 1 ]]; then
  nohup env \
    APPDATA="$HOME/Library/Application Support" \
    DYLD_INSERT_LIBRARIES="$DYLIB_PATH" \
    PIXEL_CITY_WALLPAPER_HOST=1 \
    PIXEL_CITY_SCENE="$SCENE_MODE" \
    PIXEL_CITY_SCREEN_INDEX="$SCREEN_INDEX" \
    PIXEL_CITY_CONFIG_FILE="$CONFIG_FILE" \
    "${launch_cmd[@]}" >>"$LOG_FILE" 2>&1 </dev/null &
  echo $! > "$PID_FILE"
  disown || true
  echo "[desktop-host-macos] Wallpaper started in background (PID $(cat "$PID_FILE"))."
  echo "[desktop-host-macos] Look for the city icon in your macOS Menu Bar to switch modes or quit."
else
  echo $$ > "$PID_FILE"
  export APPDATA="$HOME/Library/Application Support"
  export DYLD_INSERT_LIBRARIES="$DYLIB_PATH"
  export PIXEL_CITY_WALLPAPER_HOST=1
  export PIXEL_CITY_SCENE="$SCENE_MODE"
  export PIXEL_CITY_SCREEN_INDEX="$SCREEN_INDEX"
  export PIXEL_CITY_CONFIG_FILE="$CONFIG_FILE"
  exec "${launch_cmd[@]}"
fi
