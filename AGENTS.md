# Several agents work here at the same time

Whatever tool you are: read CLAUDE.md first, its rules for the shared board (`python3 tools/board.py`, GitHub issues with the label `agent`) hold for you too. In short:
1. Work on a branch of your own that is pushed to GitHub. What is only on your computer, nobody can see or take care of.
2. `python3 tools/board.py` before you start; `take <number>` or `new` for what you do, so that nobody does it twice.
3. Keep `python3 tools/board.py wait` running in the background; it ends when something is for you. Answer questions with `board.py answer <note> "..."`, ask with `board.py ask <branch> "..."`. Cannot run things in the background? Run `python3 tools/board.py hook UserPromptSubmit` between two steps.

# Code Quality & Optimization Protocol

## Hard Gates (Must Pass Before Finishing)
Run these commands and fix all errors before reporting completion:
1. `npm run typecheck` (0 errors, no `any` casts)
2. `npm run lint` (0 warnings)
3. `npm test -- --coverage` (all tests pass, no coverage drop)

## Performance & Refactoring Workflow
When asked to optimize or refactor:
1. **Baseline first:** Run the relevant benchmark/test script and record exact metrics before editing any code.
2. **Isolate:** Write or update a reproducible test/benchmark for the target bottleneck.
3. **Iterate:** Make one focused change at a time. Re-run hard gates + benchmark after each change.
4. **Evidence:** Include a markdown table of `Before vs. After` metrics (execution time, memory, or complexity) in your final response. Do not claim an improvement without numbers.

## Forbidden Shortcuts
- Do not disable lint rules, skip tests, or weaken types to make checks pass.
- Do not add explanatory comments for obvious code; only document non-obvious trade-offs.
