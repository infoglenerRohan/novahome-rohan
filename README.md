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
| D02 | Dev tools, org tour, first grounded prompt | Repo ✅ · [org tour screenshots](docs/day02/screenshots/) · [grounding lab](docs/day02/grounding-lab.md) ✅ · stack map (skipped for now) |
| D03 | NovaHome data model, security & sample data | Objects `Warranty__c`, `Loyalty_Member__c`, `Shipment__c` · permission sets `NovaHome_Agent_Access` / `NovaHome_Admin` · 50 sample records in `data/` · restricted-user test `NovaHomeAgentAccessTest` (5/5 pass) |
| D04 | Agentic AI: agents vs bots vs copilots | Agent `NovaHome_FAQ_Agent` (generated with Agentforce Assistant) · [preview log](docs/day04/agent-preview-log.md) (5/5 routed as expected) · [screenshots](docs/day04/screenshots/) |
| D05 | Integration basics | External Credential + Named Credential `JSONPlaceholder` · permission set `JSONPlaceholder_Callout_Access` · [Apex callout](scripts/apex/day05-jsonplaceholder-callout.apex) returns HTTP 200 ([screenshot](docs/day05/screenshots/)) |

## Working with the org

```bash
sf project retrieve start --manifest manifest/package.xml -o agentforceTrain1   # pull from org
sf project deploy start --source-dir force-app -o agentforceTrain1              # push to org
```

```bash
python3 scripts/generate-sample-data.py                                         # regenerate fictional sample data
sf data import tree --plan data/novahome-plan.json -o agentforceTrain1          # load it
sf apex run test --class-names NovaHomeAgentAccessTest -o agentforceTrain1 --synchronous   # restricted-user test
```

Salesforce-managed system metadata is excluded via `.forceignore`. All sample data is fictional (example.com emails, 555-01xx phones).
