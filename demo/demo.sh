#!/usr/bin/env bash
set -euo pipefail

# ── Contoso Copilot Monitoring Demo ─────────────────────────────
# One command to launch the full observability stack.
#
# Usage:
#   ./demo.sh              # Local only (Jaeger + Grafana)
#   ./demo.sh --azure      # Local + Azure Application Insights fan-out
#   ./demo.sh --vscode     # Local + auto-launch VS Code
#   ./demo.sh --azure --vscode

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

AZURE=false
LAUNCH_VSCODE=false

for arg in "$@"; do
  case $arg in
    --azure) AZURE=true ;;
    --vscode) LAUNCH_VSCODE=true ;;
    *) echo "Unknown flag: $arg"; exit 1 ;;
  esac
done

# ── Load env if present ─────────────────────────────────────────
if [ -f .env ]; then
  set -a; source .env; set +a
elif [ -f .env.demo ]; then
  echo "⚠️  No .env found. Copy .env.demo → .env and fill in values if using Azure."
fi

# ── Azure validation ────────────────────────────────────────────
if $AZURE; then
  if [ -z "${APPLICATIONINSIGHTS_CONNECTION_STRING:-}" ]; then
    echo ""
    echo "🔍 Attempting to read connection string from Azure deployment..."
    CONN_STR=$(az deployment group show \
      -g rg-contoso-copilot-monitoring \
      -n main \
      --query properties.outputs.appInsightsConnectionString.value \
      -o tsv 2>/dev/null || true)

    if [ -n "$CONN_STR" ]; then
      export APPLICATIONINSIGHTS_CONNECTION_STRING="$CONN_STR"
      echo "✅ Got connection string from Azure deployment"
    else
      echo "❌ APPLICATIONINSIGHTS_CONNECTION_STRING not set and could not read from Azure."
      echo "   Either set it in .env or deploy with:"
      echo "   az group create -n rg-contoso-copilot-monitoring -l eastus"
      echo "   az deployment group create -g rg-contoso-copilot-monitoring --template-file azure/main.bicep --parameters azure/main.bicepparam"
      exit 1
    fi
  fi
fi

# ── Start the stack ─────────────────────────────────────────────
echo ""
echo "🏢 Contoso Copilot Monitoring Demo"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

if $AZURE; then
  echo "📡 Mode: Local + Azure Application Insights"
  docker compose -f docker-compose.yaml -f docker-compose.azure.yaml up -d
else
  echo "📡 Mode: Local only (Jaeger + Grafana)"
  docker compose up -d
fi

# ── Health checks ───────────────────────────────────────────────
echo ""
echo "⏳ Waiting for services to be healthy..."

wait_for() {
  local name=$1 url=$2 max_attempts=30 attempt=0
  while [ $attempt -lt $max_attempts ]; do
    if curl -sf -o /dev/null "$url" 2>/dev/null; then
      echo "  ✅ $name"
      return 0
    fi
    attempt=$((attempt + 1))
    sleep 2
  done
  echo "  ❌ $name (timed out)"
  return 1
}

wait_for "OTel Collector" "http://localhost:13133/"
wait_for "Jaeger UI"      "http://localhost:16686/"
wait_for "Prometheus"     "http://localhost:9090/-/healthy"
wait_for "Grafana"        "http://localhost:3001/api/health"

# ── Print access info ───────────────────────────────────────────
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "🚀 Demo is ready!"
echo ""
echo "  📊 Grafana Dashboard  → http://localhost:3001"
echo "     Login: admin / contoso"
echo ""
echo "  🔍 Jaeger Trace UI    → http://localhost:16686"
echo "  📈 Prometheus         → http://localhost:9090"
echo "  📡 OTel OTLP Endpoint → http://localhost:4318"
echo ""

if $AZURE; then
  echo "  ☁️  Azure App Insights → https://portal.azure.com"
  echo "     (traces appear within 1-2 min, metrics within 5-10 min)"
  echo ""
fi

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "📝 Next steps:"
echo "  1. Open VS Code with Copilot Chat"
echo "  2. Use agent mode (@workspace, multi-turn, tool use)"
echo "  3. Watch traces appear in Jaeger and metrics in Grafana"
echo ""
echo "💡 VS Code launch command:"
echo "   COPILOT_OTEL_ENABLED=true OTEL_EXPORTER_OTLP_ENDPOINT=http://localhost:4318 COPILOT_OTEL_CAPTURE_CONTENT=true code ."
echo ""

# ── Auto-launch VS Code ────────────────────────────────────────
if $LAUNCH_VSCODE; then
  echo "🖥️  Launching VS Code..."
  COPILOT_OTEL_ENABLED=true \
  OTEL_EXPORTER_OTLP_ENDPOINT=http://localhost:4318 \
  COPILOT_OTEL_CAPTURE_CONTENT=true \
  code .
fi
