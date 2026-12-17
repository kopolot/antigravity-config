---
name: requesting-code-review
description: Use when completing tasks, implementing major features, or before merging to verify work meets requirements. Routes review exclusively to Neon (code-reviewer-neon, effort medium, no Orchestrator).
---

# Requesting Code Review

Dispatch a code reviewer subagent to catch issues before they cascade. The reviewer gets precisely crafted context for evaluation — never your session's history.

**Core principle:** Review early, review often.

## Model Routing (Neon Medium only, no Orchestrator)

This skill enforces execution exclusively on **Neon (`effort: medium`)** without Orchestrator delegation to Hydrogen:

- **Standalone `agy-review` session (`code-reviewer-neon` on `Gemini 4 Neon (Medium)`):** Execute the review yourself directly using [code-reviewer.md](code-reviewer.md). Do **not** spawn another subagent.
- **Inside an Orchestrator or general session:** Do **not** hand review off to the Hydrogen executor (`exit_plan_mode`) and do **not** perform the full diff review inline in your main context. Instead, dispatch `invoke_subagent` with:
  - `TypeName: "code-reviewer-neon"`
  - `Role: "Code Reviewer (Neon)"`
  - `Model: "pro"`
  Fill in the prompt template at [code-reviewer.md](code-reviewer.md).
- **Hard CLI isolation (zero parent Orchestrator turn, guaranteed `effort: medium`):** Recommend running from terminal:
  - `agy-review -i "Zrób review <BASE_SHA>..<HEAD_SHA>"`
  - `agy-review -p "Zrób review <BASE_SHA>..<HEAD_SHA>"`

## When to Request Review

**Mandatory:**
- After each task in subagent-driven development
- After completing major feature
- Before merge to main

**Optional but valuable:**
- When stuck (fresh perspective)
- Before refactoring (baseline check)
- After fixing complex bug

## How to Request

**1. Get git SHAs:**
```bash
BASE_SHA=$(git rev-parse HEAD~1)  # or: git merge-base origin/main HEAD
HEAD_SHA=$(git rev-parse HEAD)
```

**2. Dispatch Neon code reviewer (`code-reviewer-neon`):**

Call `invoke_subagent` (`TypeName="code-reviewer-neon"`, `Role="Code Reviewer (Neon)"`, `Model="pro"`), filling the template at [code-reviewer.md](code-reviewer.md).
*(If you are already running as `code-reviewer-neon` via `agy-review`, apply [code-reviewer.md](code-reviewer.md) directly without spawning a child subagent.)*

**Placeholders:**
- `{DESCRIPTION}` - Brief summary of what you built
- `{PLAN_OR_REQUIREMENTS}` - What it should do
- `{BASE_SHA}` - Starting commit
- `{HEAD_SHA}` - Ending commit

**3. Act on feedback:**
- Fix Critical issues immediately
- Fix Important issues before proceeding
- Note Minor issues for later
- Push back if reviewer is wrong (with reasoning)

## Example

```
[Just completed Task 2: Add verification function]

You: Let me request code review before proceeding.

BASE_SHA=$(git log --oneline | grep "Task 1" | head -1 | cut -d' ' -f1)
HEAD_SHA=$(git rev-parse HEAD)

[Dispatch code-reviewer-neon via invoke_subagent (Model="pro")]
  DESCRIPTION: Added verifyIndex() and repairIndex() with 4 issue types
  PLAN_OR_REQUIREMENTS: Task 2 from docs/superpowers/plans/deployment-plan.md
  BASE_SHA: a7981ec
  HEAD_SHA: 3df7661

[Subagent returns]:
  Strengths: Clean architecture, real tests
  Issues:
    Important: Missing progress indicators
    Minor: Magic number (100) for reporting interval
  Assessment: Ready to proceed

You: [Fix progress indicators]
[Continue to Task 3]
```

## Common Rationalizations

| Excuse | Reality |
|--------|---------|
| "I'll just review the diff myself instead of dispatching a reviewer" | You're the coordinator — reviewing the diff inline burns the context window you need to keep driving the work. Dispatch `code-reviewer-neon`: the diff and the evaluation live in its context, and only the findings come back to you. |
| "The reviewer needs my whole session history to understand the change" | Hand it precisely crafted context, never your session's history. That keeps the reviewer on the work product, not your thought process. |

## Red Flags

**Never:**
- Skip review because "it's simple"
- Hand off the review to Hydrogen executor
- Ignore Critical issues
- Proceed with unfixed Important issues
- Argue with valid technical feedback

**If reviewer wrong:**
- Push back with technical reasoning
- Show code/tests that prove it works
- Request clarification

See template at: [code-reviewer.md](code-reviewer.md)
