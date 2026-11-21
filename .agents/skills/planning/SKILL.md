name: planning
description: Use in plan mode or whenever writing an implementation plan. Defines how to discuss the design with the user and the required 3-section plan layout.

# Planning

## Discussion

Discuss with the user before you write the plan. Talk only about interfaces and integration:

- New or changed APIs, endpoints, messages, events, and their contracts.
- Which services call which, sync or async, and failure handling between them.
- Data stores: which ones, what is read or written, schema changes, ownership.
- Compatibility, migration, and rollout effects on other services.

Do not ask the user about implementation details. Decide them yourself.

Ask short, concrete questions. Offer options with tradeoffs and a recommendation. Get the user to agree on the big picture before you write sections 2 and 3.

When you discuss integrations (service calls, data flow, data stores), show them in a mermaid diagram. Each diagram MUST have at most 10 nodes. Split larger flows into several diagrams.

## Plan document

The plan MUST have exactly these 3 sections, in this order.

### 1. Overview (for the user)

The big picture. Keep it short and easy to scan.

- Goal and scope, plus what is out of scope.
- Interfaces and APIs: signatures, request/response shapes, events.
- Service calls and data flow between components. Use a diagram when it helps.
- Data stores: which ones, how they are used, schema changes.
- Integration risks and open questions.

No implementation details here.

### 2. Implementation notes

For the implementer.

- Files, modules, and functions to add or change.
- Order of steps and dependencies between them.
- Key algorithms, edge cases, error handling, config.
- Reuse of existing code and patterns.

### 3. Verification

How to prove the change works.

- Tests to add or update, and at which seams.
- Smoke runs: commands, requests, or scenarios to execute, with expected results.
- Checks for data stores (queries, migrations) and integrations (calls between services).
- Done criteria.