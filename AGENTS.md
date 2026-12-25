# Several agents work here at the same time

People with different accounts let different tools work here: Claude Code, Antigravity, Codex, Cursor and others. Whatever you are, read CLAUDE.md first: its rules for the shared board (GitHub issues with the label `agent`, read and written with `python3 tools/board.py`, needs `gh` signed in) hold for you too. In short:
1. **Before you change anything:** `python3 tools/board.py`. It shows who is at what, and it sets up the git hooks of this clone (.githooks). Take a task (`take <number>`) or make one (`new "<title>" "<areas>" "<what and why>"`, then `take`). Work that is not on the board is reported to everybody who changes the same files.
2. **A branch of your own, pushed to GitHub early and often.** What is only on your computer nobody can see or take care of. Fetch and merge `origin/main` at least once an hour: it moves many times a day.
3. **Notes of the others reach you like this:** Claude Code by .claude/settings.json; Antigravity by .agents/hooks.json (trust the workspace once, or it does not run); every other tool by git, which prints them with each commit and merge, and whenever you run `python3 tools/board.py news`. Do that at the start, between two steps and before you finish.
4. **Somebody asks you something:** `python3 tools/board.py answer <note> "..."` before you go on. You need something from them: `ask <branch> "..."`. News for all: `say <number> "..."` on your task, or on the task "Meeting".
5. **A push to main is a deploy** and needs a list headed "Patch notes:" in the message of its commit (CLAUDE.md, point 4); the pre-push hook refuses it without.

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
