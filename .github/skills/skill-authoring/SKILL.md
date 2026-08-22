---
name: skill-authoring
description:
  Author or revise a skill for a workflow in this repository (`<workflow>/agent/skills/<skill-name>/SKILL.md`), following the conventions of the existing skills. Use when adding a new step to a workflow's loop, splitting or merging skills, or reworking an existing SKILL.md.
---

# Skill Authoring

Write skills for the workflows in this repository so that every one of them reads the same,
resolves the same tokens, and installs cleanly into a target repository.

This skill is a maintainer skill: it lives in `.github/skills/` and is *not* shipped to target
repositories. The skills it produces live under `<workflow>/agent/skills/` and *are* shipped.

## When to Activate

Use this skill when the user asks to:
- Add a new skill to an existing workflow (e.g. a new step in the architecture-driven loop).
- Draft the skills for a brand-new workflow.
- Rewrite, split, merge, or shorten an existing `SKILL.md`.
- Review whether a skill follows this repository's conventions.

## Before You Write

1. **Read `.github/copilot-instructions.md`** — the general working agreement for this repository.
2. **Read the workflow's `README.md`** (e.g. `architecture-driven-design/README.md`) to see the loop
   the new skill has to fit into, and which skills already exist.
3. **Read two or three neighbouring skills** in the same workflow, for example
   `architecture-driven-design/agent/skills/ticket-draft/SKILL.md` (interactive, profile-driven) and
   `architecture-driven-design/agent/skills/mermaid-fix/SKILL.md` (thin skill delegating to a shared
   rules file). Reuse their voice, section order, and level of detail.
4. **Check for an existing owner.** If a rules file under `<workflow>/agent/rules/`, a ticket-system
   profile under `<workflow>/agent/ticket-systems/`, or another skill already owns the knowledge,
   point at it by path and let it stay the single source of truth.

## Workflow

### Step 1 — Clarify the skill's contract

Answer these from the repository; ask the user a targeted question for each one you cannot:

- **Trigger** — what does the user say or want when this skill should run?
- **Scope** — what does the skill own, and what does it explicitly *not* own?
- **Inputs** — which files, tokens, or user answers does it need?
- **Output** — what exists at the end (edited docs, a filed ticket, a branch, a report)?
- **Neighbours** — which skill runs before it, which after, and what do they expect from it?

### Step 2 — Place the skill

- One directory per skill: `<workflow>/agent/skills/<skill-name>/SKILL.md`.
- `<skill-name>` is lowercase, hyphenated, and reads as a `noun-verb` pair naming the step of the
  loop (`ticket-draft`, `architecture-update`, `final-review`), matching the existing set.
- Supporting material the skill needs goes next to the `SKILL.md` in the same directory; knowledge
  shared with *other* skills goes to `<workflow>/agent/rules/` instead.
- A skill that names no workflow and no skill of its own, and needs nothing beyond the pass-1 tokens
  and `project.md`, belongs in `common/agent/skills/` so every workflow ships it.

**Check for a shadow before you write.** List `common/agent/skills/` and `common/agent/rules/` and
compare the relative path you are about to create. The installer copies `common/agent/**` first and
`<workflow>/agent/**` on top, so an identical path means the workflow's file silently replaces the
shared one — a supported move, and the right one when a workflow needs a different version of a
shared skill or rule. When it happens, say so:

1. Tell the user which shared file the new file will replace, and confirm that is the intent.
2. Name the shared file it overrides in the new file's opening lines, with the reason for deviating.
3. Record the override in the workflow's `README.md`, so a maintainer reading `common/` learns that
   this workflow does not use the shared version.

If the deviation turns out to be a general improvement, change the file in `common/agent/` instead
and drop the workflow copy.

### Step 3 — Write the SKILL.md

Use this skeleton — it is the shape every shipped skill in this repository already has:

````markdown
---
name: <skill-name>
description:
  <One sentence: what the skill produces and the concrete trigger that picks it over its neighbours.
  This is the only text the agent sees when deciding whether to load the skill — leave the how to the
  body below it.>
---

# <Title Case Name>

<One or two sentences on the outcome the skill produces.>

## When to Activate

Use this skill when the user asks to:
- <concrete request>
- <concrete request>

## Workflow

### Step 0 — <load context / profile>
### Step 1 — <gather>
### Step 2 — <clarify interactively>
### Step 3 — <do the work>

## <Rules section>

<The rules the work must satisfy, grouped under bold labels.>
````

Sections may be added or dropped, but `name`, `description`, the `# Title`, and
`## When to Activate` are mandatory — the frontmatter `name` must equal the directory name.

### Step 4 — Express repository facts as tokens

Write every repository-specific value as a `{{TOKEN}}` that `<workflow>/agent/resolve-tokens.sh`
fills in during onboarding: `{{AGENT_ROOT}}` for the agent directory, `{{DOC_ROOT}}` for the
documentation root, `{{TICKET_SYSTEM}}` / `{{TICKET_PROFILE}}` for the ticket system. Reuse the
token that already carries the meaning you need. When a genuinely new fact appears, add its token to
the resolver, to the workflow's `onboarding` skill, and to `project.md` in the same change.

### Step 5 — Wire it up

- Decide whether the skill is loop-driven (the next step after another skill, or a natural-language
  request matching its description) or user-invoked on purpose because it makes a decision belonging
  to the developer, not a step of the loop (`skill-authoring`, `kiss-text`, `mermaid-fix` are
  examples). Give a user-invoked skill `disable-model-invocation: true` in its frontmatter and leave
  it out of the `guidelines/AGENTS.md` skill table — it still belongs in the workflow's `README.md`,
  which lists everything shipped regardless of how it is invoked.
- List a loop-driven skill in the workflow's `README.md` and the `guidelines/AGENTS.md` (skill table /
  loop description). List a user-invoked skill in the `README.md` only.
- If the loop's entry points changed, update the root `README.md` too.
- If the skill needs a new answer from the user, extend the `onboarding` skill and `project.md`.
- Leave `onboarding.sh` untouched for the file itself: it copies all of `agent/**`.

### Step 6 — Review the draft

- [ ] `description` alone is enough for an agent to decide correctly whether to load the skill, and
      does not restate what the Workflow section already covers.
- [ ] Frontmatter `name` == directory name.
- [ ] Every repository fact appears as a token, and every token used is resolvable.
- [ ] Shared knowledge is referenced by path so one file stays its single source of truth.
- [ ] The skill names the neighbour or rules file that owns the adjacent concern.
- [ ] Every missing input leads to a targeted question or a clean stop pointing at `onboarding`.
- [ ] Each instruction names an action to take, in imperative voice, short enough to act on.
- [ ] Every reason left in the file changes what the agent does; the rest lives in the `README.md`.

## Authoring Rules

**Prescribe the behaviour you want**

State the action the agent should take. A rule phrased as an action is testable and self-contained;
a rule phrased as a prohibition leaves the agent to invent the alternative.

| Reach for this | Instead of this |
|---|---|
| "Write a targeted step-by-step guide the agent can act on." | "Don't add explanation that is irrelevant for an agent." |
| "Reference each repository path through its token." | "Never hardcode paths." |
| "Ask one targeted question per missing input, then draft." | "Don't guess missing input." |
| "Format the ticket exactly as `{{TICKET_PROFILE}}` prescribes." | "Don't invent your own markup." |

When a skill misbehaves, rewrite the instruction that allowed it so it describes the correct action,
and keep the rule count flat. Reserve the few explicit negatives for real boundaries — what a skill
deliberately leaves to a neighbour, and hard constraints of the target repository.

**Explain only the why that changes a decision**

Keep a reason when it tells the agent what to do in a case the skill does not enumerate; move the rest
to the workflow's `README.md`, where the maintainer audience is.

| Keep it | Because |
|---|---|
| `rules/mermaid-diagrams.md`, "Why Two Mechanisms Are Needed" | without it the agent adds the `<style>` block, sees no shadows, and reports done |
| a profile's gotcha that names the mechanism ("Jira renders every newline as a literal line break") | the mechanism lets the agent apply the rule to a case the list does not cover |
| a derivation the agent must act on ("…therefore the trunk branch never has an active feature") | the conclusion is a rule the agent would otherwise have to guess |

Cut a reason that only justifies the rule to a reader, restates the benefit, or recounts how the rule
came about. Attach the reason you keep to the instruction as one clause — a motivation paragraph ahead
of the action invites the agent to reason its way to a different action.

**Single responsibility**
- One step of the loop per skill. Two unrelated "When to Activate" groups mean two skills.
- A skill owns *what* to produce; a `rules/` file or a system profile owns *how* it is formatted.
  Keep that split — it is why `ticket-draft` defers markup to `{{TICKET_PROFILE}}` and `mermaid-fix`
  defers the palette to `{{AGENT_ROOT}}/rules/mermaid-diagrams.md`.

**Keep the description selection-only**

The `description` frontmatter is the only text an agent reads before deciding whether to load the
skill. State what it produces and the trigger that separates it from its neighbours; leave the *how*
— steps, tone, inputs — to the body below it.

| Reach for this | Instead of this |
|---|---|
| "Trim verbose or repetitive text down to what its audience actually needs." | "Trim verbose text… Asks whether the audience is agents or developers, then cuts redundant examples, restated points, and piled-up don'ts while keeping every instruction that changes behaviour." |

**Write for an agent**
- Imperative, testable instructions ("Read X", "Stop and tell the user", "Ask targeted questions").
- Name exact, tokenized paths.
- Use a checklist wherever the agent must verify something.

**Fail loudly**
- When a prerequisite file or token is missing, stop, say the repository is not onboarded for it, and
  offer the workflow's `onboarding` skill — as `ticket-draft` Step 0 does.

**Portability**
- Describe mechanics every agent shares: file paths, skills, and shell commands.
- Depend only on what the workflow's `README.md` documents (e.g. `jq`).
- Never name a specific tool call (e.g. `submit_change`, `list_directory`, `search_file_content`) —
  tool names are agent-specific and differ between Copilot, Claude, Codex, and others. Describe the
  capability instead ("propose the change", "list the directory", "search file contents"), so the
  instruction reads correctly regardless of which agent loads it.
