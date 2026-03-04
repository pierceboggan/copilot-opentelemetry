# 🏢 Copilot Observability with OpenTelemetry

> A production-ready showcase of GitHub Copilot Chat monitoring using OpenTelemetry — standard telemetry, enterprise-grade observability, zero code changes required.

Enterprise teams need visibility into their AI investments. This demonstration shows how GitHub Copilot Chat's native OpenTelemetry instrumentation provides complete observability across usage, performance, and compliance — all flowing into your existing monitoring infrastructure.

---

## Why OpenTelemetry for Copilot?

Modern AI-powered development requires the same observability standards as any critical production service. OpenTelemetry provides:

✅ **Industry Standards** — Open-source, vendor-neutral semantic conventions for GenAI workloads

✅ **Zero Custom Code** — Copilot Chat emits telemetry natively; just set environment variables

✅ **Your Infrastructure** — Send data to Jaeger, Grafana, Azure Monitor, Datadog, Splunk, or any OTel-compatible backend

✅ **Complete Visibility** — Traces, metrics, and logs for every interaction, tool call, and code generation

✅ **No Vendor Lock-in** — Your telemetry data stays where you control it, with your retention policies

---

## Business Value: The Questions That Matter

Enterprise platform teams face three critical questions when deploying GitHub Copilot at scale:

### 💰 "What's our ROI?"
Track token consumption, estimate costs, and measure adoption patterns across teams. Understand which developers are leveraging agent mode and how it impacts productivity.

### ⚡ "Is it fast enough?"
Monitor latency percentiles and time-to-first-token to ensure developers aren't waiting. Identify performance bottlenecks before they impact adoption.

### 🔍 "Can we audit it?"
For compliance and security, trace every interaction: which tools were called, what code was read, and what was generated. Complete audit trails with full context.

---

## The Solution

This demo demonstrates how GitHub Copilot Chat's built-in OpenTelemetry instrumentation answers all three questions — flowing directly into the observability stack you already operate. No custom instrumentation code, no proprietary agents, no vendor lock-in.

## Prerequisites

| Requirement | Purpose |
|-------------|---------|
| **Docker Desktop** | Local observability stack (OTel Collector, Jaeger, Prometheus, Grafana) |
| **Node.js 18+** | Synthetic data seeder for dashboard visualization |
| **Azure CLI** (`az`) | Required only for Azure Monitor integration path |

---

## Quick Start

### Local Demo (Recommended for First-Time Users)

```bash
cd demo

# 1. Launch the observability stack
#    This starts: OTel Collector → Jaeger + Prometheus + Grafana
./demo.sh

# 2. Populate dashboards with realistic synthetic data
#    Generates 6 teams, 7 days of usage patterns
npx tsx seed-data.ts

# 3. Access the dashboards
#    Grafana:  http://localhost:3001  (admin / contoso)
#    Jaeger:   http://localhost:16686
#    Prometheus: http://localhost:9090
```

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
