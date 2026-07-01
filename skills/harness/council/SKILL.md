---
name: council
description: "Use when facing ambiguous decisions with significant trade-offs — triggers on architecture choices, technology selection, and design decisions with no clear right answer."
---

# Council — Structured Multi-Voice Decision Making

## Iron Law
NO MAJOR DECISION WITHOUT AT LEAST TWO OPPOSING VIEWPOINTS.

## When to Trigger
- Architecture choices (monolith vs microservice, SQL vs NoSQL)
- Technology selection (framework, library, language)
- Design decisions with no clear right answer
- Trade-offs between competing requirements
- User explicitly requests deliberation

## Process

### 1. Identify the Decision
State the decision in one clear question. Example: "Should we use WebSockets or SSE for real-time updates?"

### 2. Summon 4 Voices (Parallel)

Launch 4 independent subagents using the Agent tool, each with ONLY the question and relevant context (NOT the full conversation history — prevents anchoring bias):

| Voice | Role | Focus |
|-------|------|-------|
| **Architect** | Long-term correctness | Maintainability, extensibility, architectural alignment |
| **Skeptic** | Challenge assumptions | Simpler alternatives, hidden costs, "what if we don't?" |
| **Pragmatist** | Ship it now | Timeline, user impact, operational complexity, team skills |
| **Critic** | Find the cracks | Edge cases, failure modes, migration risks, rollback difficulty |

Each voice receives: the decision question + relevant codebase context + their role. NOT: full conversation, other voices' opinions, or user's leaning.

### 3. Synthesize

After all 4 voices report:
1. List areas of **agreement** (strong signal)
2. List areas of **disagreement** (where trade-offs live)
3. Present:
   - **Recommended option** (based on agreement weight)
   - **Key trade-off** (the real decision to make)
   - **Reversibility** (how hard to undo each option)

### 4. Record Decision

```
Write $HARNESS_DIR/memory/decision-{slug}.md
  type: decision   importance: 0.9
  body: "Context: ...\nOptions: ...\nChosen: ...\nRationale: ...\nTrade-off accepted: ..."
Then append one line to $HARNESS_DIR/memory/INDEX.md
```

## Evidence Required

- [ ] All 4 voices were summoned and reported back
- [ ] Areas of agreement and disagreement are listed
- [ ] A recommended option with key trade-off is presented
- [ ] Decision recorded in $HARNESS_DIR/memory with rationale
- [ ] No voice received the full conversation history

## Red Flags
- Skipping the Council for "obvious" decisions
- Only summoning voices that agree with you
- Reading the full conversation to all voices (anchoring)
- Not recording the decision and rationale
