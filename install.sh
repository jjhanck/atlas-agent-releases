#!/bin/bash
set -e
echo ""
echo "╔═══════════════════════════════════════╗"
echo "║  ATLAS Online Installer               ║"
echo "║  JARVIS Defense LLC                    ║"
echo "╚═══════════════════════════════════════╝"
echo ""

ATLAS_SERVER="${ATLAS_SERVER:-https://atlas.jarvisdefense.ai}"
ARCH=$(uname -m)
case "$ARCH" in
    aarch64|arm64) BIN="atlas-agent-linux-arm64" ;;
    x86_64|amd64)  BIN="atlas-agent-linux-amd64" ;;
    *) echo "Unsupported: $ARCH"; exit 1 ;;
esac
echo "[1/6] Architecture: $ARCH ($BIN)"

echo "[2/6] Installing Docker..."
if ! command -v docker &>/dev/null; then
    curl -fsSL https://get.docker.com | sh
    systemctl enable docker && systemctl start docker
else echo "  Docker already installed"; fi

echo "[3/6] Installing Ollama..."
if ! curl -s http://localhost:11434/api/tags &>/dev/null; then
    if ! command -v ollama &>/dev/null; then
        curl -fsSL https://ollama.com/install.sh | sh
    fi
    systemctl enable ollama 2>/dev/null; systemctl start ollama 2>/dev/null
    sleep 5
else echo "  Ollama already running"; fi

echo "[4/6] Downloading ATLAS agent..."
RELEASE_URL="https://github.com/jjhanck/atlas-agent-releases/releases/download/v1.1.0/$BIN"
mkdir -p /opt/atlas-agent /etc/atlas-agent
curl -sL "$RELEASE_URL" -o /opt/atlas-agent/atlas-agent || {
    echo "Download failed — trying direct..."
    # Fallback: the repo is private, need token
    echo "Error: Release repo is private. Use the USB installer instead."
    exit 1
}
chmod +x /opt/atlas-agent/atlas-agent

echo "[5/6] Creating config..."
cat > /etc/atlas-agent/config.json << EOF
{"server_url":"$ATLAS_SERVER","agent_port":9090,"heartbeat_sec":30,"telemetry_sec":10,"docker_socket":"/var/run/docker.sock","ollama_url":"http://localhost:11434"}
EOF

echo "[6/6] Setting up systemd..."
cat > /etc/systemd/system/atlas-agent.service << EOF
[Unit]
Description=ATLAS Edge Node Agent
After=network.target docker.service ollama.service
[Service]
Type=simple
ExecStart=/opt/atlas-agent/atlas-agent --config /etc/atlas-agent/config.json
Restart=always
RestartSec=5
[Install]
WantedBy=multi-user.target
EOF
systemctl daemon-reload && systemctl enable atlas-agent && systemctl start atlas-agent

echo ""
echo "═══════════════════════════════════════"
echo "  ATLAS Agent installed!"
echo "  Hostname: $(hostname)"
echo "  IP: $(hostname -I | awk '{print $1}')"
echo "  Dashboard: $ATLAS_SERVER"
echo "═══════════════════════════════════════"
