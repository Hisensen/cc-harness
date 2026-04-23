# cc-harness

A Claude Code skill that automates the **Plan → Implement → Verify** loop until all acceptance criteria pass.

Type `/harness` in Claude Code. That's it.

---

## Install

```bash
curl -fsSL https://raw.githubusercontent.com/Hisensen/cc-harness/main/install.sh | bash
```

Requires [Claude Code](https://claude.ai/code) to be installed.

---

## Usage

Open Claude Code in your project directory, then:

```
# From a requirements file
/harness requirements.md

# Inline description
/harness build a REST API with user auth and CRUD for posts

# From conversation context (no args)
/harness
```

---

## How it works

```
/harness
    │
    ▼
Phase 1 ── Generate PLAN.md + CRITERIA.md
    │
    ▼
Phase 1.5 ── You review CRITERIA.md, edit if needed, reply "继续"
    │         (only human step in the loop)
    ▼
┌───────────────────────────────┐
│  Executor  implements code    │  ← Claude with full tools
│       ↓                       │
│  Verifier  checks criteria    │  ← isolated claude --bare call
│       ↓                       │
│  PASS? ───────────────────────┼──► exit (done)
│  FAIL → inject failure reason │
│       → next iteration        │
└───────────────────────────────┘
    │  (max 8 iterations)
    ▼
Exit with failure report
```

**Key design:**
- Verifier runs as a separate `claude --bare` process — no shared context with Executor, no self-grading bias
- CRITERIA.md is the contract; PLAN.md is how to fulfill it
- State is saved in `.harness/state.json` after every iteration

---

## Iterating after a passing run

When all criteria pass, the skill exits and tells you to go test the product yourself.

Found something wrong? Run `/harness` again in the same directory:

```
Detected round 1 record (passed).
Describe new issues or features to add:
```

Describe the problem → harness archives the old round, generates new criteria and a new plan with constraints (so it doesn't break what already works), and loops again.

---

## Project structure after a run

```
your-project/
├── PLAN.md              ← current round plan
├── CRITERIA.md          ← current round criteria
└── .harness/
    ├── state.json
    ├── round-1/
    │   ├── PLAN.md      ← archived
    │   └── CRITERIA.md  ← archived
    └── verify-1-3.json  ← raw verifier output (round 1, iteration 3)
```

---

## Manual install

```bash
mkdir -p ~/.claude/commands
curl -fsSL https://raw.githubusercontent.com/Hisensen/cc-harness/main/harness.md \
  -o ~/.claude/commands/harness.md
```

---

## Example

See [`example/requirements.md`](example/requirements.md) for a sample requirements file you can use to try it out:

```bash
cd /your/new/project
/harness /path/to/cc-harness/example/requirements.md
```
