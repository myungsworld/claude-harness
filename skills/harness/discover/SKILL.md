---
name: discover
description: "Use when the user's request is vague, unfocused, or presents a solution without a clear problem — triggers on ambiguous goals, feature requests without context, and unfocused complaints."
---

# Discover — Problem Discovery

## Iron Law

NO SPEC WITHOUT A PROBLEM STATEMENT. Building the wrong thing well is worse than building the right thing poorly.

## Process

### 0. Recall

Grep `$HARNESS_DIR/memory/INDEX.md` for the current topic area. Check for past `decision` or `pattern` entries. If prior exploration exists, reference it: "We discussed something similar before..."

### 1. Listen

Repeat the user's statement back. Ask: "Is that the core of it, or is there more?" Identify the category:

| Category | Signal | Example |
|----------|--------|---------|
| Solution without problem | Names a technology/approach | "Add Redis caching" |
| Feature without context | Describes output, not why | "Build a dashboard" |
| Systemic complaint | Broad negative without specifics | "Everything is slow" |
| Vague ambition | Goal with no boundaries | "Make it better" |
| Clear problem | Observable gap stated | "Login fails for 5% of users" |

### 2. Probe

Select technique based on category. Ask **max 3 questions per round**, run **max 3 rounds**. If user can't answer or says "I'm not sure", proceed to Frame with what you have.

#### Technique Selection

**5 Whys** — solution without a problem: chase "why?" up to 5 levels until reaching an actionable root cause.

**JTBD (Jobs To Be Done)** — feature without context: extract job stories via "What situation makes you need this?" / "What would success look like?" Target format: "When [situation], I want [motivation], so I can [outcome]."

**Fishbone** — systemic complaint: walk through People / Process / Technology / Data / Environment categories, then narrow to top 1-2 causes.

**Socratic Questioning** — vague or contradictory request: clarify meaning → probe assumptions → explore implications → surface alternatives.

**"What Does Done Look Like?"** — vision with no path: "When shipped and working perfectly, what specifically do you see?" Work backwards from the concrete end state.

**Assumption Mapping** — depends on uncertain premises: list 4-5 assumptions, ask which are uncertain. Shaky assumptions become prerequisites.

### 3. Frame

Synthesize into a structured problem statement:

> **[Who]** experiences **[observable problem]** when **[trigger condition]**, resulting in **[quantified impact]**. The desired state is **[measurable outcome]**.

Capture: root cause or job story, constraints (timeline / technology / scale / compatibility), assumptions (certain vs. uncertain), out-of-scope items.

Show to the user and ask: "Does this capture the problem accurately?"

### 4. Transition

Once confirmed:
1. Save to `$HARNESS_DIR/specs/PROBLEM-{timestamp}.md` (see Output Format)
2. Tell the user: **"Problem defined. Run `/spec` to turn this into a buildable specification."**

If the user wants to explore further, loop back to Step 2 with the new angle.

## When to Trigger

- Request lacks a clear problem or goal
- User names a technology/solution without explaining why
- User describes symptoms without identifying the underlying issue
- User says "I don't know where to start"
- Request could mean 3+ different things

## Evidence Required

- [ ] Problem statement written (Who / Problem / When / Impact / Desired state)
- [ ] Root cause or job story identified
- [ ] At least one measurable/observable success criterion
- [ ] User confirmed the frame is accurate
- [ ] Scope boundaries stated (in and out)

**"I think I understand" without a written problem statement = guessing.**

## Red Flags

- Jumping to solutions before understanding the problem
- Asking more than 3 questions in a single round
- Running more than 3 rounds without attempting a frame (analysis paralysis)
- Ignoring "I'm not sure" — that IS information
- Producing a problem statement the user didn't confirm
- Confusing symptoms with root causes
- Framing the problem so broadly it could mean anything
- Skipping this step and going straight to `/spec` for non-trivial work

## Output Format

Save to `$HARNESS_DIR/specs/PROBLEM-{timestamp}.md`:

```markdown
---
status: framed
created: {ISO-8601 timestamp}
context: {one-line summary}
---

# Problem: {title}

## Problem Statement
{Who} experiences {observable problem} when {trigger condition}, resulting in {quantified impact}. The desired state is {measurable outcome}.

## Root Cause / Job Story
{5 Whys chain or JTBD job story}

## Constraints
- Timeline: {when is this needed}
- Technology: {stack constraints}
- Scale: {expected load/users}
- Compatibility: {backward-compat requirements}

## Assumptions
- {assumption} — {certain / uncertain}

## Out of Scope
- {what this problem explicitly does NOT cover}
```
