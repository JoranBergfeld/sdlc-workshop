# Plan Station: Choose Your Spec Path

This station compares three ways to specify the same priority-field feature: Plan Agent, OpenSpec, and SpecKit. Pick one path for the lab, then use the other two reference specs to compare trade-offs.

## Target feature
Add a `priority` field to TODO items with `low`, `medium`, and `high`; default existing seeded items to `medium`; and sort TODOs high-to-low in the UI.

## Comparison table
| Tool | Primary artifact | Best fit | Trade-off | Reference |
|---|---|---|---|---|
| Plan Agent | Conversational Markdown spec from `/plan` | Fast drafting with no extra tool install | Least structured and easiest to let drift unless saved carefully | `specs/plan-agent.md` |
| OpenSpec | Versioned change folder under `openspec/changes/priority-field/` | Lightweight governance and reviewable spec history | Requires learning a small file convention | `specs/openspec/changes/priority-field/` |
| SpecKit | Phase-gated constitution, spec, plan, and tasks | Teams adopting a more formal spec-driven workflow | More ceremony than a small feature may need | `specs/speckit/` |

## When to consider each
- Consider Plan Agent when you need a quick first draft, cannot install extra packages, or want to work directly in Copilot CLI or VS Code.
- Consider OpenSpec when you want a durable Markdown change record that is easy to review in pull requests.
- Consider SpecKit when the team wants explicit phase gates, constitution-style guardrails, and a repeatable spec-to-plan-to-tasks workflow.

## Suggested lab flow
1. Read the target feature above.
2. Choose one tool handout: `plan-agent.md`, `openspec.md`, or `speckit.md`.
3. Produce or inspect that tool's priority-field spec.
4. Compare your output with the two reference specs you did not author.

## Facilitator note
This is a buffet station, not a sequential menu. Participants should leave knowing how to pick a planning approach, not having completed all three paths.
