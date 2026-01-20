#!/bin/bash
# Install terminaut-daemon and set up LaunchAgent

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DAEMON_NAME="terminaut-daemon"
INSTALL_DIR="$HOME/.local/bin"
PLIST_NAME="com.peteknowsai.terminaut-daemon.plist"
LAUNCH_AGENTS_DIR="$HOME/Library/LaunchAgents"

echo "╔══════════════════════════════════════════════════════════════╗"
echo "║             Terminaut Daemon Installer                       ║"
echo "╚══════════════════════════════════════════════════════════════╝"
echo ""

# Check for Bun
if ! command -v bun &> /dev/null; then
    echo "❌ Error: Bun is required but not installed."
    echo "   Install with: curl -fsSL https://bun.sh/install | bash"
    exit 1
fi

echo "📦 Building daemon..."
cd "$SCRIPT_DIR"
bun build --compile --outfile "$INSTALL_DIR/$DAEMON_NAME" src/index.ts

echo "✅ Daemon built: $INSTALL_DIR/$DAEMON_NAME"

# Ensure LaunchAgents directory exists
mkdir -p "$LAUNCH_AGENTS_DIR"

# Stop existing daemon if running
if launchctl list | grep -q "$PLIST_NAME" 2>/dev/null; then
    echo "🛑 Stopping existing daemon..."
    launchctl unload "$LAUNCH_AGENTS_DIR/$PLIST_NAME" 2>/dev/null || true
fi

# Create LaunchAgent plist
echo "📝 Creating LaunchAgent..."
cat > "$LAUNCH_AGENTS_DIR/$PLIST_NAME" << EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>com.peteknowsai.terminaut-daemon</string>
    <key>ProgramArguments</key>
    <array>
        <string>$INSTALL_DIR/$DAEMON_NAME</string>
    </array>
    <key>RunAtLoad</key>
    <true/>
    <key>KeepAlive</key>
    <dict>
        <key>SuccessfulExit</key>
        <false/>
    </dict>
    <key>StandardOutPath</key>
    <string>/tmp/terminaut-daemon.log</string>
    <key>StandardErrorPath</key>
    <string>/tmp/terminaut-daemon.log</string>
    <key>EnvironmentVariables</key>
    <dict>
        <key>HOME</key>
        <string>$HOME</string>
        <key>PATH</key>
        <string>/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin</string>
    </dict>
    <key>ThrottleInterval</key>
    <integer>5</integer>
</dict>
</plist>
EOF

echo "✅ LaunchAgent created: $LAUNCH_AGENTS_DIR/$PLIST_NAME"

# Load the daemon
echo "🚀 Starting daemon..."
launchctl load "$LAUNCH_AGENTS_DIR/$PLIST_NAME"

# Wait a moment and check if it's running
sleep 1
if lsof -i :19876 &>/dev/null; then
    echo ""
    echo "╔══════════════════════════════════════════════════════════════╗"
    echo "║                    Installation Complete!                    ║"
    echo "╠══════════════════════════════════════════════════════════════╣"
    echo "║  ✅ Daemon installed: $INSTALL_DIR/$DAEMON_NAME"
    echo "║  ✅ LaunchAgent loaded (runs on login)"
    echo "║  ✅ WebSocket server: ws://localhost:19876"
    echo "║                                                              ║"
    echo "║  Commands:                                                   ║"
    echo "║    View logs:  tail -f /tmp/terminaut-daemon.log             ║"
    echo "║    Stop:       launchctl stop $PLIST_NAME                    ║"
    echo "║    Start:      launchctl start $PLIST_NAME                   ║"
    echo "║    Uninstall:  launchctl unload ~/Library/LaunchAgents/$PLIST_NAME"
    echo "╚══════════════════════════════════════════════════════════════╝"
else
    echo "⚠️  Daemon may not have started. Check logs:"
    echo "   tail -f /tmp/terminaut-daemon.log"
fi
