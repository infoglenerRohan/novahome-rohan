# NovaHome: Agentforce + Data 360 Expert Program

My 60-day build for the Agentforce + Data 360 Expert Program (20-Nov-2026 → 18-Jan-2027).
Every task builds the same fictional appliance retailer, **NovaHome**, ending in the
*NovaHome Agentic Customer Operations* capstone (D54–D60).

- **Repo:** https://github.com/infoglenerRohan/novahome-rohan
- **Org:** personal Developer Edition with Agentforce + Data 360 (CLI alias `agentforceTrain1`)
- **Source:** `force-app/` (Salesforce DX, API 65.0)
- **Evidence:** `docs/dayNN/` (screenshots, prompt outputs, diagrams)

## Progress

| Day | Topic | Evidence |
|---|---|---|
| D01 | Free Agentforce + Data 360 org, default Employee agent | (screenshot) |
| D02 | Dev tools, org tour, first grounded prompt | Repo ✅ · [org tour screenshots](docs/day02/screenshots/) (AI Models pending) · grounding lab ⏳ · stack map ⏳ |

## Working with the org

```bash
sf project retrieve start --manifest manifest/package.xml -o agentforceTrain1   # pull from org
sf project deploy start --source-dir force-app -o agentforceTrain1              # push to org
```

Salesforce-managed system metadata is excluded via `.forceignore`.
