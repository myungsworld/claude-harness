---
name: tdd
description: "Test-Driven Development. Triggers on new feature implementation or bug fix. Enforces Red→Green→Refactor: write a failing test first, write minimum code to pass, then clean up. No production code without a failing test. Evidence required: show Red output, Green output, and refactor step."
---

# TDD — Test-Driven Development

## Iron Law

NO PRODUCTION CODE WITHOUT A FAILING TEST FIRST.

## Process

### Red → Green → Refactor

1. **Red**: Write a failing test that describes the desired behavior
   - Test name reads like a spec: `it("returns 401 when token is expired")`
   - Run the test — confirm it fails for the right reason

2. **Green**: Write the minimum code to make the test pass
   - Do not write more than needed
   - Do not optimize yet
   - Run the test — confirm it passes

3. **Refactor**: Clean up without changing behavior
   - Extract duplicates, rename for clarity, simplify
   - Run tests again — must still pass

### Cycle
Repeat for each behavior. One test, one behavior, one cycle.

## When to Trigger
- `/go` subagents: always
- New function or method being written
- Bug fix (write regression test first)

## Evidence Required

- [ ] Failing test output (Red phase): the test name and failure message
- [ ] Passing test output (Green phase): `✓` with the same test name
- [ ] Test covers behavior, not implementation (no mocking internals)
- [ ] Refactor step completed OR explicitly noted as unnecessary with reason

**No evidence = not done.**

## Red Flags
- Writing implementation before any test exists
- Test that tests implementation details instead of behavior
- Skipping the refactor step
- Multiple behaviors in one test
