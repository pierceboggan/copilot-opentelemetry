# 🏢 Contoso Copilot Agent Monitoring Demo

Enterprise observability for GitHub Copilot Chat — traces, metrics, and events powered by [OpenTelemetry GenAI semantic conventions](https://github.com/open-telemetry/semantic-conventions/blob/main/docs/gen-ai/), flowing into the monitoring stack you already run.

## The Scenario

Contoso is a Fortune 500 company with 500+ developers using GitHub Copilot. Their platform engineering team needs answers to three board-level questions:

1. **"What's our ROI?"** — Token consumption, estimated cost, and agent-mode adoption trends
2. **"Is it fast enough?"** — Latency percentiles and time-to-first-token for developer experience
3. **"Can we audit it?"** — Full trace of every tool call, file read, and code generation

This demo shows how Copilot Chat's built-in OTel instrumentation answers all three — with zero custom code.

## Prerequisites

- **Docker Desktop** — for the local observability stack
- **Node.js 18+** — for the synthetic data seeder
- **Azure CLI** (`az`) — only if using the Azure path

## Quick Start (Local)

```bash
cd demo

# 1. Start the stack (OTel Collector → Jaeger + Prometheus + Grafana)
./demo.sh

# 2. Seed dashboards with realistic synthetic data
npx tsx seed-data.ts

# 3. Open the UIs
#    Grafana:  http://localhost:3001  (admin / contoso)
#    Jaeger:   http://localhost:16686
```

### Generate Real Traces

Launch VS Code with OTel environment variables pre-configured:

```bash
./demo.sh --vscode
```

Then use Copilot Chat in agent mode — every interaction produces a full trace tree visible in Jaeger and metrics in Grafana.

## Quick Start (Azure)

For enterprise audiences — same telemetry, landing in Azure Monitor / Application Insights:

```bash
cd demo

# 1. Deploy Azure infrastructure
az group create -n rg-contoso-copilot-monitoring -l eastus
az deployment group create -g rg-contoso-copilot-monitoring \
  --template-file azure/main.bicep \
  --parameters azure/main.bicepparam

# 2. Start local stack with Azure fan-out
./demo.sh --azure

# 3. Seed with synthetic data
npx tsx seed-data.ts
```

## Architecture

```
VS Code (Copilot Chat)
  │  OTLP/HTTP
  ▼
OTel Collector
  ├──► Jaeger        (traces)       → localhost:16686
  ├──► Prometheus    (metrics)      → localhost:9090
  ├──► Grafana       (dashboards)   → localhost:3001
  └──► App Insights  (Azure path)   → Azure Portal
```

## What's Inside

| Path | Purpose |
|------|---------|
| [`demo.sh`](demo/demo.sh) / [`demo-teardown.sh`](demo/demo-teardown.sh) | One-command launch and cleanup |
| [`docker-compose.yaml`](demo/docker-compose.yaml) | OTel Collector + Jaeger + Prometheus + Grafana |
| [`seed-data.ts`](demo/seed-data.ts) | Synthetic data generator — 6 teams, 7 days, realistic patterns |
| [`grafana/`](demo/grafana/) | Auto-provisioned Grafana dashboards |
| [`azure/main.bicep`](demo/azure/main.bicep) | Bicep IaC for App Insights + Log Analytics |
| [`azure/workbook-template.json`](demo/azure/workbook-template.json) | Azure Monitor Workbook (importable) |
| [`azure/kql-queries.md`](demo/azure/kql-queries.md) | Pre-built KQL queries for App Insights |
| [`DEMO_GUIDE.md`](demo/DEMO_GUIDE.md) | **Full demo script with talking points** |

## Grafana Dashboard Panels

| Panel | What It Answers |
|-------|-----------------|
| Token Usage Rate | Are we spending more on input or output tokens? |
| Agent Invocation Duration (p50/p95/p99) | Is agent mode fast enough? |
| Tool Calls by Name | Which tools are most valuable? |
| Time to First Token | How long do developers wait before seeing output? |
| Sessions Over Time | Is adoption growing? |
| LLM Call Duration by Model | Should we switch models for cost/speed? |
| Team Breakdown | How does usage vary across engineering teams? |

## Teardown

```bash
cd demo

# Stop local Docker stack
./demo-teardown.sh

# Also delete Azure resources (if deployed)
./demo-teardown.sh --azure
```

## Key Takeaways

- **Zero instrumentation code** — Copilot Chat emits OTel natively; just set two env vars
- **Industry standard** — follows [OTel GenAI Semantic Conventions](https://github.com/open-telemetry/semantic-conventions/blob/main/docs/gen-ai/), not a proprietary format
- **No vendor lock-in** — data flows to Jaeger, Grafana, Azure Monitor, Datadog, Splunk, or any OTel-compatible backend
- **Your infrastructure, your retention policies** — telemetry stays where you control it
