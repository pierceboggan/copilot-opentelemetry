# 🏢 Contoso Copilot Agent Monitoring — Demo Guide

## The Story

> **Contoso** is a Fortune 500 enterprise with 500+ developers adopting GitHub Copilot. Sarah, their VP of Engineering and AI Enablement lead, has three board-level questions she needs to answer:
>
> 1. **"What's our ROI?"** — How many tokens are we consuming, what's the estimated cost, and are developers actually using agent mode?
> 2. **"Is it fast enough?"** — What's the latency? Are developers waiting or flowing?
> 3. **"Can we audit it?"** — For compliance and security, can we see exactly what the AI did — which tools it called, what code it read, what it generated?
>
> Today we'll show how Copilot Chat's new OpenTelemetry instrumentation answers all three — piped directly into the observability stack Contoso already runs.

---

## Prerequisites

- **Docker Desktop** (for the local observability stack)
- **VS Code** with **GitHub Copilot Chat** extension (agent mode support)
- **Azure CLI** (`az`) — only for the Azure path
- **Node.js 18+** — only for the seed data script

---

## Path A: Local Demo (Jaeger + Grafana)

Best for: conferences, offline demos, quick setup.

### Setup

```bash
cd demo

# Start the full stack (OTel Collector + Jaeger + Prometheus + Grafana)
./demo.sh

# (Optional) Seed dashboards with synthetic data so they're not empty
npx tsx seed-data.ts
```

### Demo Flow

#### Act 1: "We turned on observability with zero code changes"

**Talking points:**
- Copilot Chat now ships with built-in OpenTelemetry instrumentation
- It follows the [OTel GenAI Semantic Conventions](https://github.com/open-telemetry/semantic-conventions/blob/main/docs/gen-ai/) — industry standard, not proprietary
- Zero overhead when off. Two env vars to turn on. Data goes wherever you point it.

**Show:**
1. Open the `.vscode/settings.json` — point out just 4 lines of config
2. Emphasize: no custom code, no SDK integration, no agent modification

#### Act 2: "Let's see what an agent interaction looks like"

**Do:**
1. Open VS Code (launched with OTel env vars)
2. In Copilot Chat, use agent mode with a prompt that triggers multiple tools:

   > *"Look at the codebase structure, find any TypeScript files with TODO comments, and suggest improvements"*

   or

   > *"Read the README, then add a new API endpoint for user preferences with tests"*

3. Wait for the agent to complete (multi-turn, multiple tool calls)

**Show in Jaeger** (http://localhost:16686):
1. Service: `copilot-chat` → Find Traces
2. Click the latest trace — show the **span waterfall**:
   - `invoke_agent copilot` (parent — full orchestration)
     - `chat gpt-4o` (first LLM call — plans the approach)
     - `execute_tool readFile` (reads relevant files)
     - `execute_tool searchFiles` (searches codebase)
     - `chat gpt-4o` (second LLM call — generates response)
3. Click a `chat` span → show attributes:
   - `gen_ai.usage.input_tokens` / `output_tokens` — **"this is your cost per call"**
   - `gen_ai.response.finish_reasons` — did it complete or get cut off?
   - `copilot_chat.time_to_first_token` — **"how long the developer waited"**

**Key line:**
> *"Every agent interaction produces a full trace tree. Sarah can now see exactly what Copilot did, how long it took, and what it cost — for every developer, every day."*

#### Act 3: "Now let's look at the fleet-wide dashboard"

**Show in Grafana** (http://localhost:3001, login: admin/contoso):
1. Open **"Contoso Copilot Agent Overview"** dashboard
2. Walk through each panel:

| Panel | What it answers | Key talking point |
|-------|----------------|-------------------|
| **Token Usage Rate** | Are we spending more on input or output? | *"Input tokens = context. Output = generation. If input is 10x output, developers are getting great context-aware answers."* |
| **Agent Invocation Duration (p50/p95/p99)** | Is agent mode fast enough? | *"P50 under 10s means most interactions feel instant. P99 tells you about the long tail."* |
| **Tool Calls by Name** | Which tools are most valuable? | *"readFile and searchFiles dominate — Copilot is actually reading your codebase, not hallucinating."* |
| **Time to First Token** | How long do developers wait before they see output? | *"TTFT under 1 second means streaming feels real-time."* |
| **Sessions Over Time** | Is adoption growing? | *"Week-over-week session growth = organic adoption. This is your ROI chart."* |
| **LLM Call Duration by Model** | Should we switch models? | *"If Claude Sonnet 4.6 is fast enough for 80% of queries vs Opus 4.6, you can save significantly."* |
| **Stat panels (bottom row)** | Executive summary | *"Four numbers Sarah puts in her board deck: sessions, tokens, tool calls, avg response time."* |

**Key line:**
> *"This isn't a vendor dashboard — it's YOUR Prometheus, YOUR Grafana, YOUR data retention policies. We just emit standard OTel."*

---

## Path B: Azure Demo (Application Insights)

Best for: customer meetings, enterprise audiences, Azure shops.

### Setup

```bash
cd demo

# 1. Deploy Azure infrastructure with Bicep
az group create --name rg-contoso-copilot-monitoring --location eastus
az deployment group create \
  --resource-group rg-contoso-copilot-monitoring \
  --template-file azure/main.bicep \
  --parameters azure/main.bicepparam

# 2. Start local stack with Azure fan-out
./demo.sh --azure

# 3. (Optional) Seed with synthetic data
npx tsx seed-data.ts
```

### Demo Flow

#### Acts 1 & 2: Same as Path A

(Use the same VS Code interaction and Jaeger trace walkthrough)

#### Act 3: "And it all lands in Azure Monitor — the tool you already run"

**Show in Azure Portal:**

1. **App Insights → Transaction Search**
   - Filter for "invoke_agent" operations
   - Click a trace → **End-to-end transaction details**
   - Show the same span waterfall as Jaeger, but in Azure native UX
   - **"No new tools to learn. This is the same App Insights your ops team already monitors production with."**

2. **App Insights → Logs (KQL)**

   Run the token cost query:
   ```kql
   let inputCostPer1K = 0.005;
   let outputCostPer1K = 0.015;
   customMetrics
   | where timestamp > ago(1h)
   | where name == "gen_ai.client.token.usage"
   | extend model = tostring(customDimensions["gen_ai.request.model"]),
            tokenType = tostring(customDimensions["gen_ai.token.type"])
   | summarize totalTokens = sum(value) by model, tokenType
   | extend estimatedCost = round(iff(tokenType == "input",
       totalTokens / 1000 * inputCostPer1K,
       totalTokens / 1000 * outputCostPer1K), 4)
   | order by estimatedCost desc
   ```

   **"Sarah's finance team can now project monthly Copilot costs by model, by team, with real data — not estimates."**

3. **Azure Monitor Workbook**
   - Import `azure/workbook-template.json` via Workbooks → New → Advanced Editor
   - Show the pre-built "Contoso Copilot Agent Monitoring" workbook
   - Same panels as Grafana but native Azure, shareable across the org
   - **"This workbook is a template. Contoso shares it across all their engineering teams via Azure."**

**Key line:**
> *"Everything you saw today — traces, metrics, cost data — flows through the OpenTelemetry standard. Today it's Azure Monitor. Tomorrow it could be Datadog, Splunk, or Grafana Cloud. No lock-in."*

---

## Closing Talking Points

### For the ROI conversation:
- *"You can now measure token consumption per team, per model, per day. Pair that with developer velocity metrics and you have a real ROI story — not anecdotes."*
- *"If output tokens are high and PR cycle time is dropping, that's AI-assisted code generation working. If input tokens are high and tool calls are frequent, that's deep codebase understanding."*

### For the security/compliance conversation:
- *"With `captureContent` enabled, you get a full audit trail of every prompt sent and response received. With it disabled (the default), you still get operation metadata for compliance — without ever seeing sensitive code."*
- *"All data stays in YOUR infrastructure. We emit; you decide where it goes."*

### For the engineering leadership conversation:
- *"This is the same observability pattern you use for production services. Now your AI tools get the same treatment — SLOs, alerting, dashboards. AI isn't a black box anymore."*

---

## Teardown

```bash
# Stop Docker stack
./demo-teardown.sh

# Also delete Azure resources (if deployed)
./demo-teardown.sh --azure
```

---

## Troubleshooting

| Issue | Fix |
|-------|-----|
| No traces in Jaeger | Check OTel Collector logs: `docker logs contoso-otel-collector` |
| Grafana shows "No data" | Wait 30s for Prometheus scrape, or run `npx tsx seed-data.ts` |
| Azure data not appearing | Traces: wait 1-2 min. Metrics: wait 5-10 min. Check collector logs for azuremonitor errors. |
| VS Code OTel not working | Ensure env vars are set BEFORE launching VS Code (not after). Check `COPILOT_OTEL_ENABLED=true`. |
| `demo.sh --azure` fails | Run `az login` first. Ensure resource group exists (`az group create -n rg-contoso-copilot-monitoring -l eastus`). |
