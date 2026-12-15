<!-- MobiArmour PR Template (Engineering Guidelines v1.0) -->

**Title:** <!-- short description of change -->
**Issue Link:** <!-- Jira/GitHub link if applicable -->

## 1. Invariants (MUST)
- What invariants does this code rely on?
- How are they enforced (types, checks, validation)?
- What conditions MUST never happen?

-
-

## 2. Execution Flow (SHOULD)
- Is the flow (validate → execute → side effects → return) clear?
- Are error-handling paths explicit?

Input →
Validation →
Computation →
Side Effects →
Response →

## 3. Determinism
- Are loops bounded?
- Any shared/mutable state? Who owns it?
- Any non-deterministic behavior? (async, concurrency, external systems)

## 4. Logic Simplicity
- Is any branch duplicated?
- Has unnecessary cleverness been avoided?
- Is this the simplest expression of the idea?

## 5. Performance / Footprint
- How many passes over data?
- Any large allocations or O(n²) risks?
- Hot path considerations?

Reason for optimization (if any):

## 6. Expressiveness & Safety
- Are names meaningful and constraint-reflecting?
- Are invalid states unrepresentable?
- Are types better than strings?

## 7. System & Security Considerations
- What happens under high load?
- How does this behave if dependencies fail?
- Could this be abused?
- Logging/monitoring added?

## 8. Tests Included
- [ ] Unit tests
- [ ] Edge-case tests
- [ ] Abuse-case tests
- [ ] Concurrency tests (if needed)

---
### Reviewer Notes
<!-- Reviewer fills this during review. -->
**Strengths:**
**Areas to Improve:**
**Approval Conditions:**

**Code Design Doc:** <!-- link to docs/DESIGN.md or attach -->
