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
