# Pre-built KQL Queries for App Insights

Copy-paste these into **App Insights → Logs** to explore Copilot agent telemetry.

---

## 🔍 Agent Invocations

```kql
// All agent invocations with duration, model, and token counts
requests
| where timestamp > ago(1h)
| where name contains "invoke_agent"
| project timestamp, 
    duration,
    agent = tostring(customDimensions["gen_ai.agent.name"]),
    model = tostring(customDimensions["gen_ai.request.model"]),
    inputTokens = toint(customDimensions["gen_ai.usage.input_tokens"]),
    outputTokens = toint(customDimensions["gen_ai.usage.output_tokens"]),
    turns = toint(customDimensions["copilot_chat.turn_count"]),
    success = success
| order by timestamp desc
```

## 💰 Token Usage & Cost Estimation

```kql
// Token consumption by model with estimated cost
// Adjust $/token to your agreement pricing
let inputCostPer1K = 0.005;
let outputCostPer1K = 0.015;
customMetrics
| where timestamp > ago(24h)
| where name == "gen_ai.client.token.usage"
| extend model = tostring(customDimensions["gen_ai.request.model"]),
         tokenType = tostring(customDimensions["gen_ai.token.type"])
| summarize totalTokens = sum(value) by model, tokenType
| extend estimatedCost = iff(tokenType == "input", 
    totalTokens / 1000 * inputCostPer1K, 
    totalTokens / 1000 * outputCostPer1K)
| order by estimatedCost desc
```

## 🛠️ Tool Usage Breakdown

```kql
// Which tools are being called and how often
customMetrics
| where timestamp > ago(24h)
| where name == "copilot_chat.tool.call.count"
| extend toolName = tostring(customDimensions["copilot_chat.tool.name"]),
         success = tostring(customDimensions["copilot_chat.tool.success"])
| summarize totalCalls = sum(value) by toolName, success
| order by totalCalls desc

// Tool execution duration
customMetrics
| where timestamp > ago(24h)
| where name == "copilot_chat.tool.call.duration"
| extend toolName = tostring(customDimensions["copilot_chat.tool.name"])
| summarize avgDurationMs = avg(value), 
    p95DurationMs = percentile(value, 95),
    maxDurationMs = max(value)
    by toolName
| order by avgDurationMs desc
```

## ⚡ Performance

```kql
// LLM call latency by model (p50, p95, p99)
customMetrics
| where timestamp > ago(1h)
| where name == "gen_ai.client.operation.duration"
| extend model = tostring(customDimensions["gen_ai.request.model"])
| summarize p50 = percentile(value, 50),
    p95 = percentile(value, 95),
    p99 = percentile(value, 99),
    count = count()
    by model

// Time to first token
customMetrics
| where timestamp > ago(1h)
| where name == "copilot_chat.time_to_first_token"
| summarize p50 = percentile(value, 50),
    p95 = percentile(value, 95),
    avg = avg(value)
```

## 📊 Usage Trends

```kql
// Hourly session and token trend (great for showing adoption)
customMetrics
| where timestamp > ago(7d)
| where name in ("copilot_chat.session.count", "gen_ai.client.token.usage")
| summarize total = sum(value) by bin(timestamp, 1h), name
| render timechart
```

## 🔐 Audit Trail (with captureContent enabled)

```kql
// Full prompt/response content for compliance review
// Requires COPILOT_OTEL_CAPTURE_CONTENT=true
traces
| where timestamp > ago(1h)
| where message contains "gen_ai" or message contains "copilot_chat"
| project timestamp, message, 
    severityLevel,
    customDimensions
| order by timestamp desc
```
