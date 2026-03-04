# Contoso Copilot Agent Monitoring Demo

Showcase [OpenTelemetry GenAI instrumentation for Copilot Chat](https://github.com/microsoft/vscode-copilot-chat/pull/3917) — traces, metrics, and events flowing into enterprise observability infrastructure.

## Quick Start

```bash
cd demo

# Local stack (Jaeger + Grafana)
./demo.sh

# With Azure Application Insights
az group create -n rg-contoso-copilot-monitoring -l eastus
az deployment group create -g rg-contoso-copilot-monitoring --template-file azure/main.bicep --parameters azure/main.bicepparam
./demo.sh --azure

# Seed dashboards with synthetic data
npx tsx seed-data.ts

# Launch VS Code with OTel enabled
./demo.sh --vscode
```

## What's Inside

| File | Purpose |
|------|---------|
| `demo.sh` / `demo-teardown.sh` | One-command launch and cleanup |
| `docker-compose.yaml` | OTel Collector + Jaeger + Prometheus + Grafana |
| `azure/main.bicep` | Bicep IaC for App Insights + Log Analytics |
| `azure/workbook-template.json` | Azure Monitor Workbook (importable) |
| `azure/kql-queries.md` | Pre-built KQL queries for App Insights |
| `grafana/` | Auto-provisioned Grafana dashboards |
| `seed-data.ts` | Synthetic OTel data generator |
| `DEMO_GUIDE.md` | **Full demo script with talking points** |

## Demo Narrative

> Contoso's 500+ developers use Copilot Chat in agent mode. Their platform engineering team needs to answer: *What's our ROI? Is it fast enough? Can we audit it?*
>
> With Copilot Chat's built-in OTel instrumentation, they pipe traces, metrics, and events into their existing Azure Monitor stack — no custom code, no vendor lock-in.

See [DEMO_GUIDE.md](demo/DEMO_GUIDE.md) for the full walkthrough.
