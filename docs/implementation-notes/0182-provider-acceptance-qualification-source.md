# Provider acceptance planner: qualification check source

Recorded: 2026-12-15 (Asia/Jakarta). Implementation-local, non-normative.

`scripts/prepare_provider_acceptance.py` (note 0014) already refused a production snapshot whose `Codex Governance Authority` check was not bound to App 4864946. Since Codex #62 the production ruleset also binds `Governance Qualification` to the GitHub Actions App (integration 15368), but the planner did not check that binding, so a snapshot with an unbound or differently bound qualification check would still have produced a plan.

The planner now refuses such a snapshot with `qualification-source-changed`. The test fixture carries the production binding, and three new cases (binding removed, bound to another App, non-integer) are refused. A read-only snapshot of production ruleset `23193929`, taken on 15 December 2026, still produces a plan.

No network access, credential, production mutation, permit or publication authority is added.