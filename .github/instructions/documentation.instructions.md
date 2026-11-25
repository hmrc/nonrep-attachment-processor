---
description: "Maintain attachment processing and dependency documentation alongside changes to service behavior, configuration, and tests."
applyTo: "src/main/scala/uk/gov/hmrc/nonrep/attachment/**,src/main/resources/**,src/test/scala/uk/gov/hmrc/nonrep/attachment/**,it/src/test/scala/uk/gov/hmrc/nonrep/attachment/**,documentation/**"
---

# Keep documentation in sync

When a change affects pipeline ordering, API contracts, external calls, message acknowledgement, cleanup, error handling, retry behavior, configuration, or observability, update the directly affected sections of the canonical documentation in the same change:

- `documentation/processor-flowchart.md`
- `documentation/microservice-dependencies.md`

Follow the repository-local workflow in [attachment-documentation](../skills/attachment-documentation/SKILL.md). For refactors or test-only changes that do not change documented behavior, do not rewrite documentation unnecessarily.

| Change | Update |
|---|---|
| Pipeline order, parsing, signing, acknowledgement, cleanup, or error handling | Successful and error diagrams and notes in `processor-flowchart.md` |
| Routes, responses, limits, defaults, or observability | Relevant processor flow notes |
| Storage, queue, signing, Metastore, or other external integrations | `microservice-dependencies.md` and affected processor flow sections |

Then run `scripts/check-documentation.sh` and `git diff --check`. Update Implementation references when files move.

Embed Mermaid flowcharts in Markdown only, with separate successful and error-flow diagrams and default styling. Use lowercase filenames, `-flowchart.md` for service/API flow documents, and the fixed `microservice-dependencies.md` name for dependency architecture.

Verify claims against executed code, preserve unrelated edits, and update diagrams and adjacent explanations together. Validate each edited Mermaid block; explicitly report unavailable or failed validation rather than claiming success. Do not use existing prose as proof of retries, metrics, dead-letter handling, or rollback guarantees.
