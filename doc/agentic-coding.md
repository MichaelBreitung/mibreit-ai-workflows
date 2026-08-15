<style>
/* Remove Mermaid drop shadows globally */
.node .drop-shadow, .edgePath .drop-shadow { filter: none !important; }
.node foreignObject div { filter: none !important; }
svg .node rect, svg .node polygon { filter: none !important; fill: #ffffff !important; stroke: #cccccc !important; }

/* Remove subgraph (cluster) drop shadows and force light background */
.cluster .drop-shadow { filter: none !important; }
.cluster rect { filter: none !important; fill: #f5f5f5 !important; stroke: #cccccc !important; }

/* White background for all Mermaid diagrams */
.mermaid, .mermaid svg, pre.mermaid { background-color: #ffffff !important; }
svg[id^="mermaid"] { background-color: #ffffff !important; }

/* stateDiagram-v2: light state boxes with readable text */
.stateGroup rect, .statediagram-state rect { fill: #e3f2fd !important; stroke: #1565c0 !important; }
.stateGroup .state-title, .statediagram-state .state-title { fill: #0d47a1 !important; }
.stateLabel .label { color: #0d47a1 !important; fill: #0d47a1 !important; }
</style>

# Stages of Agentic Development

Agentic development sits on a spectrum defined by one tradeoff: **how much autonomy the agent holds vs. how much the human stays in the loop.** The stages below run from *no structure* to *no supervision* — but this is not a maturity ladder where "further" is "better." Each is the *right* choice for a different context, team, and codebase. Choosing the wrong stage for your situation is where most pain comes from.

The deciding questions are always:
- **Where does the source of truth live**, and who maintains it?
- **How do requirements evolve** — inside the agent loop, or through human conversation outside it?
- **Who is the primary reader** of the artifacts — machines, or people?

---

## 0. Vibe Coding

**Prompt, accept, repeat — no source of truth.**

No plan, no architecture, no persisted intent. The human reacts to whatever the agent produces and steers by feel. Truth lives nowhere durable.

- **Human role:** reactive — accept/reject, nudge.
- **Agent role:** generates freely, one prompt at a time.
- **When it makes sense:** throwaway prototypes, spikes, learning, one-off scripts — anything you will *not* maintain.
- **Watch-outs:** genuinely dangerous the moment the code is meant to live. No memory, no rationale, no maintainability. Fine for a weekend spike; not for anything with a future.

---

## 1. Human-Driven Development

**The agent performs small, distinct tasks; the human orchestrates.**

The human decomposes the work, decides sequencing, and reviews each step. The agent is a fast, competent executor of well-scoped units — "write this function," "refactor this module," "add this test" — but does not own the plan. Truth lives in the human's head and in the code.

- **Human role:** high — decomposition, orchestration, review of every step.
- **Agent role:** low autonomy — bounded, verifiable tasks.
- **When it makes sense:**
  - Sensitive, high-risk, or poorly understood code where mistakes are expensive.
  - Exploratory work where the goal itself is still fuzzy.
  - Onboarding to agentic flows — building trust before granting autonomy.
- **Watch-outs:** the human is the bottleneck; throughput is capped by orchestration speed. Little leverage on large or repetitive work.

---

## 2. Architecture-Driven Development

**The agent acts more autonomously, but the human stays involved through the architecture.**

The architecture documentation is the source of truth. The human — as architect — distills evolving intent into a coherent, human-readable design (arc42 or similar): system shape, decisions, and rationale. The agent reads that architecture, derives work from it, implements, and keeps docs and code reconciled. The human governs *direction* through architecture and design decisions rather than micro-managing tasks.

Crucially, this works **not only for greenfield but especially for existing codebases**: if no architecture exists, capturing it is the initial step, and everything flows from there. That makes it the natural on-ramp for introducing agentic flows into an established project.

- **Human role:** medium-high — owns the architecture, design decisions, and ticket derivation; reviews outcomes against the documented design.
- **Agent role:** medium-high autonomy — plans and implements within the documented guardrails.
- **When it makes sense:**
  - Brownfield projects adopting agentic development — architecture-first is the entry point.
  - Teams where **requirements evolve outside the agent loop** — through discussions with devs and input from managers, funneled through the architect. The architecture doc becomes the boundary between the messy human world and the deterministic agent world.
  - Any project that must stay understandable and maintainable by humans over time.
- **Watch-outs:** the failure mode is **silent drift** — prose doesn't fail a build when code diverges. Mitigate by keeping docs at the behaviour/rationale altitude (not file paths and class names, which age fast), by re-verifying doc claims against code, and by treating drift as tracked technical debt.

---

## 3. Spec-Driven Development

**The human steps further out; the agent works from formal specs and maintains a traceability graph.**

Intent is captured up front as formal, machine-tractable artifacts (requirements, stories, acceptance criteria, ADRs) — often a tree of many small files with index files. The agent implements against them, and automated audits enforce that code and tests trace back to the spec. You can move very fast, because the agent owns more of the decision-making.

- **Human role:** lower — defines specs up front, then largely delegates; relies on the agent to make correct decisions.
- **Agent role:** high autonomy — implements and self-verifies against the spec graph.
- **When it makes sense:**
  - **Greenfield projects** where intent can be formalized before code exists.
  - High-velocity build-out where speed matters more than deep human familiarity with the code.
  - Work well-suited to machine-checked traceability and coverage.
- **Watch-outs:**
  - **Growth and shifting requirements hurt.** As the project grows and needs change, the spec tree becomes hard for humans to hold in their heads.
  - **Devs may lose the ability to change things themselves** and can only hope the agent can — communication with the agent becomes the bottleneck, not the code.
  - Optimized for machines over humans: the narrative and rationale fragment across the tree, so people get facts but lose the through-line.

---

## 4. Fully Autonomous / Self-Driving Loops

**The agent runs a continuous loop (or a swarm of them) with minimal human touch per iteration.**

The agent plans, implements, tests, and self-corrects on its own — the "Ralph"-style loop, background PR agents, dependency-bump bots, multi-agent swarms. The human moves from *defining specs* to *setting goals and reviewing outcomes*.

- **Human role:** lowest — sets goals, reviews results, intervenes on exception.
- **Agent role:** highest autonomy — owns the full plan-build-verify cycle.
- **When it makes sense:**
  - Well-bounded, repetitive, or mechanical work (upgrades, migrations, routine fixes).
  - Tasks with strong, objective success signals the agent can check itself against.
- **Watch-outs:** an emerging frontier. Every Stage 3 risk intensifies — correctness reliance, communication bottleneck, drift — and it only works on top of very strong automated verification. Weak feedback loops turn autonomy into an expensive gamble.

---

## The Cross-Cutting Enabler: Verification

Verification is not a stage — it is the substrate that makes every stage's autonomy *safe*, and it runs orthogonal to the whole spectrum.

**The more autonomy you grant, the stronger the objective feedback loop must be:** types, tests (TDD), CI, and — at the spec-driven end — automated traceability audits. You can only move the human further out to the degree the machine can check itself. Autonomy without verification isn't a higher stage; it's a bet. Every step down this list should be paid for with a stronger safety net.

---

## These Are Dials, Not a Ladder

Autonomy is only *one* axis. Others move independently, and a mature setup tunes each on its own:

- **Structure:** single agent vs. multi-agent orchestration (planner + implementers + reviewer).
- **Interaction mode:** synchronous / in-editor vs. asynchronous / background agents.
- **Verification strength:** human review → tests → formal audit.

Treating these as separate dials prevents the trap of thinking "higher stage = more advanced = better."

---

## Choosing a Stage

The stages run left to right from *no structure* to *no supervision*. The colour gradient signals the same thing the whole document does: the further right you move, the stronger the verification safety net has to be.

```mermaid
%%{init: {'theme':'base','themeVariables':{'fontSize':'14px','lineColor':'#90a4ae'}}}%%
flowchart LR
    classDef vibe fill:#eceff1,stroke:#607d8b,color:#37474f
    classDef s1 fill:#e8f5e9,stroke:#2e7d32,color:#1b5e20
    classDef s2 fill:#e3f2fd,stroke:#1565c0,color:#0d47a1
    classDef s3 fill:#fff8e1,stroke:#f9a825,color:#f57f17
    classDef s4 fill:#fce4ec,stroke:#c2185b,color:#880e4f

    S0["<b>0 · Vibe Coding</b><br/>no source of truth"]:::vibe
    S1["<b>1 · Human-Driven</b><br/>human orchestrates tasks"]:::s1
    S2["<b>2 · Architecture-Driven</b><br/>docs = source of truth"]:::s2
    S3["<b>3 · Spec-Driven</b><br/>formal spec graph"]:::s3
    S4["<b>4 · Autonomous</b><br/>self-driving loops"]:::s4

    S0 --> S1 --> S2 --> S3 --> S4
```

Remember this is a dial, not a ladder: further right means *more autonomy*, not *better*. The right stage is the one that matches your context — and each step right has to be paid for with a stronger objective feedback loop.

| Stage | Agent autonomy | Human involvement | Source of truth | Primary reader | Best fit | Main risk |
|---|---|---|---|---|---|---|
| **0 · Vibe coding** | Ad hoc | Reactive | Nowhere | — | Throwaway prototypes | Unmaintainable; no memory |
| **1 · Human-driven** | Low | Orchestrates every task | Human + code | Human | Risky / exploratory work | Human is the bottleneck |
| **2 · Architecture-driven** | Medium–High | Owns architecture & decisions | Architecture docs (narrative) | Human | Brownfield + evolving intent | Silent doc drift |
| **3 · Spec-driven** | High | Defines specs, then delegates | Formal spec graph (many files) | Machine | Greenfield, high velocity | Unmaintainable as it grows; communication bottleneck |
| **4 · Fully autonomous** | Highest | Sets goals, reviews outcomes | Goals + automated checks | Machine | Bounded, verifiable, repetitive work | Intensified drift; needs strong verification |

These stages are not mutually exclusive, and the boundaries are a dial, not a switch. A healthy team **mixes them**: vibe coding for a spike, human-driven for the risky corners, architecture-driven as the default backbone, spec-driven bursts for well-bounded greenfield modules, and autonomous loops for mechanical work with strong checks.

The honest summary: **more autonomy is not the goal — the right amount of autonomy for your context is.** The more your requirements are negotiated between humans, and the more your code must remain human-maintainable, the more you want the human kept meaningfully in the loop.