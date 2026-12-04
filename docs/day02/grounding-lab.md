# Day 2 Grounding Lab: Ungrounded vs Grounded

**Goal:** show why an LLM needs *your* data. Same question, two Flex prompt templates:
one with no context (ungrounded), one with NovaHome's policy text in the prompt (grounded).

| | |
|---|---|
| **Templates** | [`NovaHome_Warranty_QA_Ungrounded`](../../force-app/main/default/genAiPromptTemplates/NovaHome_Warranty_QA_Ungrounded.genAiPromptTemplate-meta.xml) · [`NovaHome_Warranty_QA_Grounded`](../../force-app/main/default/genAiPromptTemplates/NovaHome_Warranty_QA_Grounded.genAiPromptTemplate-meta.xml) |
| **Type** | Flex (`einstein_gpt__flex`), one text input `Question` |
| **Model** | GPT 5.6 Luna (`sfdc_ai__DefaultGPT56Luna`) |
| **How run** | Deployed as metadata with `sf project deploy`; executed via the Prompt Template Generations API (`/einstein/prompt-templates/{name}/generations`), also viewable in Prompt Builder |
| **Date** | 04-Dec-2026 |

---

## The prompts

**Ungrounded:**
```
You are a customer service assistant for NovaHome, an appliance retailer.

Question: {!$Input:Question}
```

**Grounded:**
```
You are a customer service assistant for NovaHome, an appliance retailer.
Answer ONLY using the policy below. If the answer is not in the policy, say
"I don't have that information" and offer to connect the customer with an agent.

### NovaHome Warranty Policy
- All major appliances (refrigerators, washers, dryers, ovens, dishwashers) carry a 2-year warranty covering parts and labour.
- Loyalty Gold members receive 1 additional year (3 years total).
- Small appliances (kettles, toasters, blenders) have a 1-year warranty, replacement only (no repairs).
- Claims require the original order number and must be filed within 30 days of the fault appearing.
- Not covered: misuse, power surges, cosmetic damage, or repairs by unauthorised technicians.

Question: {!$Input:Question}
```

---

## Test 1: "What is NovaHome's warranty policy?"

**Ungrounded:**
> I do not have information about NovaHome's warranty policy. Please refer to the warranty terms provided with your appliance or contact NovaHome customer service for the applicable coverage, duration, exclusions, and claim requirements.

**Grounded:**
> NovaHome's warranty policy is as follows.
> - Major appliances, including refrigerators, washers, dryers, ovens, and dishwashers, have a 2-year warranty covering parts and labour.
> - Loyalty Gold members receive an additional year, for 3 years total.
> - Small appliances, including kettles, toasters, and blenders, have a 1-year replacement-only warranty. Repairs are not covered.
> - Claims require the original order number and must be filed within 30 days of the fault appearing.
> - The warranty does not cover misuse, power surges, cosmetic damage, or repairs performed by unauthorised technicians.

## Test 2: a real customer question
*"I bought a NovaHome refrigerator 18 months ago and it stopped cooling. How many years is it covered for, and do I need to pay for the repair?"*

**Ungrounded:**
> Coverage depends on the refrigerator model and the warranty terms provided with your purchase. I do not have enough information to confirm the coverage period or whether repair costs apply.
>
> Please check your warranty documentation or contact NovaHome with your proof of purchase and model number. At 18 months, the refrigerator may still be covered under a standard warranty, but labor, parts, transport, or accidental damage may be excluded. You should avoid arranging an independent repair until NovaHome confirms coverage, because this could affect the warranty.

**Grounded:**
> Your refrigerator is covered for 2 years from purchase, so it remains under warranty at 18 months. Parts and labour are covered, so you do not need to pay for the repair, provided the fault was not caused by misuse, a power surge, cosmetic damage, or an unauthorised repair. You must submit the claim within 30 days of the fault appearing and provide the original order number.

## Test 3: question NOT covered by the policy (grounded only)
*"Is accidental damage covered?"*

> I don't have that information. I can connect you with a NovaHome agent.

---

## What I noticed

- **Ungrounded didn't outright hallucinate**: GPT 5.6 Luna admitted it didn't know. But the answer is **useless to a customer**, and in Test 2 it started **guessing** ("may still be covered under a standard warranty", "labor, parts, transport… may be excluded"). That's the hallucination risk: plausible-sounding terms NovaHome never wrote.
- **Grounded answered precisely and correctly**: every fact (2 years, parts & labour, 30-day window, order number, exclusions) traces back to the policy text. Nothing invented.
- **Grounding also controls refusal**: in Test 3 the "answer ONLY from the policy" instruction made it decline and escalate instead of guessing, which is exactly the behaviour the capstone requires (R2: *"if unknown, say so and offer escalation"*).

## Takeaway
_(Rohan: add 1–2 lines in your own words.)_

> **Note:** the policy text is fictional, written for this training scenario. Here it's
> *static* grounding (text pasted into the prompt). Later days replace it with *dynamic*
> grounding (record merge fields, Flow/Apex, Data 360 retrievers / RAG), so the agent pulls
> the real policy at runtime.
