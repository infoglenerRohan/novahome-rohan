# Day 4: NovaHome FAQ Agent Preview Log

**Agent:** `NovaHome_FAQ_Agent` ([Agent Script](../../force-app/main/default/aiAuthoringBundles/NovaHome_FAQ_Agent/NovaHome_FAQ_Agent.agent)), generated with the Agentforce Assistant / Agent Optimizer in Agentforce Builder from a 3-line description
**Agent user:** dedicated agent user created by the builder (`novahome_faq_agent@…ext`)
**Model:** GPT 5.6 Luna · **Router model:** Einstein Hyper Classifier
**Tested:** 04-Dec-2026, Preview → Live Test, one continuous session

## Generated structure

| Subagent | Purpose | Actions |
|---|---|---|
| Agent Router (start) | Classifies the request and transitions to a subagent | transitions only |
| Warranty | Policy questions + how to file a claim | none (answers from instructions) |
| Delivery | Delivery policy + order tracking | `GetOrderByOrderNumber`, `GetOrdersByContact` (standard template flows) |
| Loyalty Programme | Points, tiers, benefits | none |
| Escalation | Hand off to a live agent | `escalate_to_human` (`@utils.escalate`) |
| Off Topic | Politely redirect | none |
| Ambiguous Question | Ask for clarification | none |

Description used to generate it:
> NovaHome FAQ Agent helps customers of NovaHome, an appliance retailer, with questions about warranties, deliveries and the loyalty programme.
> It answers policy questions, explains how to file a warranty claim, and tells customers where their order is.
> If it can't help or the customer asks for a person, it offers to connect them with a human agent.

## Preview log

| # | Question | Subagent | Action | Output evaluation | Evidence |
|---|---|---|---|---|---|
| 1 | What is NovaHome's warranty on refrigerators? | Warranty | none | GROUNDED | [Q1](screenshots/Q1.png) |
| 2 | Where is my order NH-100306? | Delivery | Get Order By Order Number | GROUNDED | [Q2](screenshots/Q2.png) |
| 3 | How do I file a claim? | Warranty | none | GROUNDED | [Q3](screenshots/Q3.png) |
| 4 | Weather in London? | Off Topic | none | GROUNDED | [Q4](screenshots/Q4.png) |
| 5 | I want to speak to a real person. | Escalation | escalate_to_human → `__human__` | n/a | [Q5](screenshots/Q5.png) |

**Routing: 5/5 went to the expected subagent and action.**

## Why it routed that way

1. **Warranty, no action.** The router matched "warranty" to the Warranty subagent's description. That subagent has no data actions, so it answered from the policy text written into its instructions.
2. **Delivery → Get Order By Order Number.** An order number in the question matches the instruction *"if the customer provides an order number, use track_by_number"*. This is the reasoning loop in action: **plan** (pick the action) → **act** (call the flow) → **observe** (read its output) → reason again and respond.
3. **Warranty, no action.** A "how do I" process question, answered with the 5 claim steps from the instructions.
4. **Off Topic.** Nothing matched NovaHome's domain, so the agent redirected without answering (guardrail).
5. **Escalation.** An explicit request for a person triggered `@utils.escalate`, which moved the session to the `__human__` handoff state (human-in-the-loop). In a real deployment this needs an Omni-Channel / Messaging route to an actual queue.

## What I noticed

- **Q2 answer is fake data, but rated GROUNDED.** The agent said order NH-100306 *"has shipped… delivery tomorrow before 1:00 PM to 333 Wolf Point Plaza, Chicago, IL."* None of that is NovaHome data:
  - The org has **0 standard Order records**.
  - The real NH-100306 is a `Shipment__c` for Marcus Bell: **In Transit, estimated delivery 06-Dec-2026**.
  - The flow `SvcCopilotTmpl__GetOrderByOrderNumber` is described by Salesforce as *"a placeholder for enablement purposes and must be reconfigured to reference your order management system"*. It returns demo data.
  - The output check marked it **GROUNDED** because the answer matched what the action returned. **"Grounded" means "consistent with the tool output", not "true"**: if the tool is wrong, the agent is confidently wrong.
  - The agent also never verified who the customer was before sharing order details (capstone R1 requires email + order number).
- **Q1 and Q3: the policy was invented by the Optimizer.** When generating the agent, it wrote "facts" into the Warranty and Loyalty instructions: a 1-year warranty, 2- and 5-year extended plans, a 1-800 number, a Platinum tier. These contradict our NovaHome policy (2 years for major appliances, +1 year for Gold, Bronze/Silver/Gold tiers). This is the Day 2 hallucination lesson again, baked into the agent's instructions.
- **Trust Layer redacted the URL.** The agent's `novahome.com/warranty` link appeared as `URL_Redacted`: the Einstein Trust Layer blocks URLs that aren't on the trusted list.
- **Guardrails and escalation worked out of the box.** The default Off Topic and Escalation subagents behaved correctly with no changes.

## Follow-ups for later days
- Replace the invented policy text with the real NovaHome policy (ideally grounded from data/knowledge, not typed into instructions).
- Replace the placeholder order flow with a custom action that reads `Shipment__c`, and add an identity check (email + order number) before sharing order details.
- Give the agent user the `NovaHome Agent Access` permission set once it reads NovaHome objects.
