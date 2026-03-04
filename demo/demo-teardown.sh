#!/usr/bin/env bash
set -euo pipefail

# ── Contoso Copilot Monitoring Demo — Teardown ─────────────────
# Stops all containers and optionally removes Azure resources.
#
# Usage:
#   ./demo-teardown.sh              # Stop Docker only
#   ./demo-teardown.sh --azure      # Stop Docker + delete Azure resource group

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

AZURE=false
for arg in "$@"; do
  case $arg in
    --azure) AZURE=true ;;
  esac
done

echo "🧹 Tearing down Contoso Copilot Monitoring Demo..."
echo ""

# ── Stop Docker stack ───────────────────────────────────────────
echo "🐳 Stopping Docker containers..."
docker compose -f docker-compose.yaml -f docker-compose.azure.yaml down --remove-orphans 2>/dev/null || \
docker compose down --remove-orphans 2>/dev/null || true

echo "  ✅ Docker containers stopped"

# ── Azure teardown ──────────────────────────────────────────────
if $AZURE; then
  echo ""
  echo "☁️  Deleting Azure resource group: rg-contoso-copilot-monitoring"
  echo "   (this may take a minute...)"
  az group delete --name rg-contoso-copilot-monitoring --yes --no-wait 2>/dev/null && \
    echo "  ✅ Azure resource group deletion initiated (async)" || \
    echo "  ⚠️  Could not delete resource group (may not exist or az CLI not configured)"
fi

echo ""
echo "✅ Teardown complete."
