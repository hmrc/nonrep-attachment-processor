---
name: attachment-documentation
description: "Create, review, or maintain this repository's attachment processor and microservice dependency documentation. Use for embedded Mermaid success and error flowcharts, API flows, dependency diagrams, and documentation updates following code changes."
---

# Attachment documentation workflow

Documents live in `documentation/` with Mermaid embedded directly in the `.md` file (no separate `.mmd`). Update the existing files in place and use them as layout templates, not proof of behavior:

| File | Diagram | Supporting sections |
|---|---|---|
| `processor-flowchart.md` | Separate successful and error `flowchart` blocks | Processing stages, Error outcomes, Implementation references |
| `microservice-dependencies.md` | `flowchart LR` | Service dependencies, operational notes, Implementation references |

All documentation filenames must be lowercase. Service/API flow documents end in `-flowchart.md`; dependency architecture documentation is always `microservice-dependencies.md`, the exception to that suffix rule. `documentation/` is relative to the repository root.

## Audience

Write for QA, business analysts (BAs), and architects. Readers should understand the service's purpose, flow, decisions, success and failure outcomes, and dependency responsibilities without needing low-level developer knowledge.

- Use plain language and explain necessary technical terms or acronyms.
- Describe what happens and its observable consequences, not classes, methods, stream operators, internal types, or SDK mechanics.
- Retain behavior that matters for testing and architecture, such as operation ordering, retries, message deletion, and partial completion. Explain these outcomes without implementation jargon.
- Keep dependency documentation at system-context level with concise role descriptions. Omit configuration examples, buffer sizes, library versions, deployment commands, and other low-level developer detail unless explicitly requested.
- Use Implementation references for traceability rather than copying source-level detail into the narrative. Deep code investigation is required for accuracy, but its detail does not all belong in the published documentation.

## 1. Trace from code, not memory

Run `git status --short` and read the existing documents. Preserve unrelated edits. For maintenance, inspect the requested changes and trace affected callers, helpers, and tests; ask for the comparison base if unclear.

Start in `src/main/scala/uk/gov/hmrc/nonrep/attachment/`, then follow executed paths:

| Subject | Starting points |
|---|---|
| Pipeline order and successful-result metrics | `service/Processor.scala` |
| Startup, application sink, and HTTP lifecycle | `server/NonrepMicroservice.scala`, `server/Routes.scala` |
| SQS receive, parsing, and acknowledgement | `service/Queue.scala` |
| S3 download and cleanup | `service/Storage.scala` |
| ZIP extraction, metadata, and repacking | `service/Bundle.scala`, `app/zip/ZipUtils.scala` |
| Signing requests, parallel branches, and response handling | `service/Sign.scala` |
| Glacier archive operations and vault naming | `service/Glacier.scala` |
| Metastore requests and AWS request signing | `service/Update.scala`, `service/RequestsSigner.scala` |
| Error types and logging | `package.scala`, `utils/ErrorHandler.scala` |
| Settings and observability | `server/ServiceConfig.scala`, `app/metrics/Prometheus.scala`, `src/main/resources/` |

Use focused tests in `src/test/scala/uk/gov/hmrc/nonrep/attachment/` and `it/src/test/scala/uk/gov/hmrc/nonrep/attachment/` to clarify contracts. Search for shared helpers before assuming stage-specific behavior.

For each claim, identify its implementation source. Configuration or a dependency declaration alone does not prove an executed call, retry, metric, endpoint, or guarantee. Ask when scope or intended behavior is unclear; document discrepancies instead of silently assuming intended behavior.

## 2. Flowchart conventions

Use fenced `mermaid` blocks with `flowchart` syntax, not `graph` or architecture-specific notation. Keep renderer-default styling: no custom `style`, `classDef`, or theme overrides unless explicitly requested.

### Successful flow

- Keep the primary diagram focused on the successful path, grouped into named phases such as Receive, Transform, Store and finalise, and Report.
- Preserve actual operation ordering, parallel branches, and join requirements. Do not depict parallel signing as sequential calls.
- Keep labels short and readable; use unique node IDs and quote labels containing punctuation. Prefer `flowchart TD` for processing order.

### Error flows

- Add separate embedded error diagrams under an Error flows heading in the same Markdown file. Split further by failure category only if it improves readability.
- Show the failure trigger, skipped work, error reporting, and acknowledgement or persistence outcome.
- Group failures only when subsequent handling is equivalent. Distinguish parse/download failures that request SQS deletion from failures that bypass deletion, and distinguish SQS deletion failure from S3 cleanup failure after acknowledgement.
- Show failure of error-path cleanup itself where implemented. Distinguish errors carried as values from unhandled stream failures; do not imply every exception reaches the application sink.
- State only implemented retry, redelivery, dead-letter, metric, or rollback behavior. Buffer sizes and concurrency limits are not retry counts. Completed external side effects are not automatically rolled back.
- Put detailed causes and operational caveats in a compact outcomes table rather than long diagram labels.

## 3. Architecture diagram conventions

- Prefer a grouped `flowchart LR` overview separating the processor boundary from callers, external services, and infrastructure.
- Point dependency arrows from the caller to the resource it calls, including resources polled by the processor. Explain that arrows show dependency direction, not execution order.
- Keep ZIP helpers and stream stages inside the processor boundary; they are not separate microservices.
- Verify protocols, operations, response handling, and conditional calls against connector code and startup wiring. Do not invent upstream producers, downstream consumers, scrapers, deployment guarantees, or retention policies.
- Add an interface table for operations, purpose, conditions, and failure handling, plus relative links to relevant implementation files from the document.

## 4. Secrets

Never reproduce credentials, key digests, private payloads, account identifiers, or account-specific endpoints. Use symbolic resource names instead of real queue URLs. Structural checks are not a comprehensive secret scan.

## 5. Validate

1. Extract and validate every new or edited embedded Mermaid block with available Mermaid validation tooling. Use local/repository tooling; do not transmit private repository content to third-party services.
2. Preview diagrams when a compatible renderer is available. Check label readability, phase boundaries, and crossing edges.
3. If validation or preview is unavailable, requires sign-in, or fails, report the limitation explicitly. Do not claim a successful validation or install tooling without approval.
4. Check Markdown fences, lowercase filenames, relative implementation links, and the presence of requested success, error, and dependency views. No standalone source comparison is needed for embedded-only documentation.
5. Review diagrams and adjacent text against the traced implementation, including cleanup failures, parallel work, partial persistence, and error logging. Remove contradictory claims in the sections being updated. Check that QA, BAs, and architects can understand the flows and outcomes without low-level developer knowledge.
6. Run `scripts/check-documentation.sh`, then `git diff --check` and review the final diff. The script checks structure and links, not Mermaid syntax or implementation correctness. Documentation-only changes do not require Scala builds or application tests; code changes still require their normal targeted validation.
7. Summarize changed documents and checks, with any unresolved evidence or validation limitations. Do not commit unless requested.

## 6. Maintain

Update matching documents in the same change as code that alters pipeline stages, routes, limits, configuration, error handling, or integrations (see [documentation instructions](../../instructions/documentation.instructions.md)). Update Implementation references when source files move, and record newly noticed ordering or error-precedence behavior in the notes.

Update only affected sections, keeping diagrams and adjacent prose consistent. Do not rewrite docs for behavior-preserving refactors or create alternate summaries. This repository-local workflow runs on demand and does not require a personal skill or CI service.
