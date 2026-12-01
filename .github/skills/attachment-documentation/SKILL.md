---
name: attachment-documentation
description: "Use when creating, updating, or reviewing the Mermaid documentation in documentation/ (attachment processor success and error flowcharts, microservice dependency architecture diagram) and OpenAPI specifications for this repository."
---

# Attachment documentation workflow

Documents live in `documentation/` with Mermaid embedded directly in the `.md` file (no separate `.mmd`) and OpenAPI specs in YAML. Update the existing files in place and use them as layout templates, not proof of behavior:

| File | Type | Sections (in order) |
|---|---|---|
| `processor-flowchart.md` | Mermaid (Separate successful and error `flowchart` blocks) | Purpose, Successful flow, Checks and outcomes (ordered table), Error Flows, Error outcomes (table), Behaviour notes, Glossary (when needed), Implementation references |
| `microservice-dependencies.md` | Mermaid (`flowchart LR`) | Purpose, Diagram, Interfaces and responsibilities (table), Boundaries, Implementation references |
| `specs/openapi.yaml` | OpenAPI 3.0.3 | Service description, management endpoints (ping, version, metrics) with responses |
| `specs/attachment-bundle.yaml` | Schema (OpenAPI) | Attachment bundle structure, nested components, and required fields |

All documentation filenames must be lowercase. Service/API flow documents end in `-flowchart.md`; dependency architecture documentation is always `microservice-dependencies.md`, the exception to that suffix rule. `documentation/` is relative to the repository root.

## Audience

The documentation is used by QA, business analysts (BAs), and architects, not only developers. Readers must understand the flows without low-level developer knowledge.

- Use plain language and explain necessary technical terms or acronyms.
- Describe what happens and its observable consequences, not classes, methods, stream operators, internal types, or SDK mechanics.
- State checks and observable success/failure outcomes so QA can derive test cases; state rules and relevant limits so BAs can confirm requirements. This is a queue-driven processor: do not invent HTTP submission responses.
- Explain dependencies by purpose and verified responsibility or ownership so architects can assess impact.
- Keep code-level detail confined to Implementation references and explain necessary terms in a short Glossary. Omit configuration examples, buffer sizes, library versions, deployment commands, and tooling detail unless explicitly requested; put requested developer detail in a separate Technical details section.

## 1. Trace from code, not memory

Run `git status --short` and read the existing documents. Preserve unrelated edits. For maintenance, inspect the requested changes and trace affected callers, helpers, and tests; ask for the comparison base if unclear.

Read, in order, under `src/main/scala/uk/gov/hmrc/nonrep/attachment/`:

1. `server/Routes.scala` – HTTP route definitions, response shapes, and status codes.
2. `service/Processor.scala` and `server/NonrepMicroservice.scala` - stage order, completion, and error reporting.
3. `service/Queue.scala` and `service/Storage.scala` - job parsing, downloads, queue deletion, and original bundle cleanup.
4. `service/Bundle.scala`, `app/zip/ZipUtils.scala`, and `service/Sign.scala` - bundle checks and parallel signing.
5. `service/Glacier.scala`, `service/Update.scala`, and `service/RequestsSigner.scala` - archive and Metastore operations.
6. `server/ServiceConfig.scala`, `package.scala`, `utils/ErrorHandler.scala`, `app/metrics/Prometheus.scala`, and `src/main/resources/` - operational surfaces, settings, and error semantics.

Use focused tests in `src/test/scala/uk/gov/hmrc/nonrep/attachment/` and `it/src/test/scala/uk/gov/hmrc/nonrep/attachment/` to clarify contracts. Search for shared helpers before assuming stage-specific behavior.

For each claim, identify its implementation source. Configuration or a dependency declaration alone does not prove an executed call, retry, metric, endpoint, or guarantee. Ask when scope or intended behavior is unclear; document discrepancies instead of silently assuming intended behavior.

## 2. Flowchart conventions

Use fenced `mermaid` blocks with `flowchart` syntax, not `graph` or architecture-specific notation. Keep renderer-default styling: no custom `style`, `classDef`, or theme overrides unless explicitly requested.

- Use `flowchart TD` for processing order, with phases Receive, Transform, Store and finalise, and Report.
- Keep the successful stage order: receive job, read reference, download, unpack, sign attachment and metadata in parallel, join both signatures, create bundle, archive, update Metastore, delete queued job, clean up original bundle, report completion.
- Keep node labels short; put explanation in ordered checks/outcomes tables and notes. Use distinct shapes for decisions, failure outcomes, and external systems where helpful.
- Put separate error diagrams under `## Error Flows` in the same Markdown file. Show failure triggers, skipped work, reporting, and queue or storage outcomes.
- Group failures only when subsequent handling is equivalent. Distinguish parse/download errors that request queue deletion, processing errors that bypass deletion, queue deletion failure, and original bundle cleanup failure after queue deletion. Include failure of error-path deletion itself.
- Distinguish handled job errors from unexpected failures that stop processing. Do not imply all exceptions reach the same error handler.
- Describe only implemented retries, redelivery, metrics, and rollback behavior. Concurrency limits are not retry counts; completed external actions are not automatically undone.

## 3. Architecture diagram conventions

- Use `flowchart LR` with grouped boundaries for this microservice and its dependencies; include upstream callers only when verified.
- Dependencies: SQS job queue, S3 original bundle storage, Signatures service, Glacier archive storage, and Elasticsearch Metastore. Verify executed calls before adding other services.
- Point arrows from the caller to its dependency, including polled resources. Label arrows with purpose, not processing order.
- Keep internal helpers inside the processor boundary; they are not separate microservices. Do not invent monitoring services, consumers, or retention guarantees.
- Keep the interface table focused on purpose, responsibility, and relevant conditions. Use symbolic resource names rather than real endpoints.

## 4. Secrets

Never reproduce credentials, key digests, private payloads, account identifiers, or account-specific endpoints. Use symbolic resource names instead of real queue URLs. Structural checks are not a comprehensive secret scan.

## 5. Validate

1. Validate every new or edited Mermaid block with local/repository tooling and preview if available. Do not transmit private content to third-party services. Report unavailable or failed validation; do not install tooling without approval or claim an unperformed check passed.
2. For OpenAPI specs, verify that YAML is well-formed (check with `yamllint` or equivalent if available) and that all `$ref` paths exist and are correct. Confirm endpoint descriptions match the actual route implementation.
3. Run `scripts/check-documentation.sh` for structure and links; it does not validate Mermaid syntax, OpenAPI schema, or implementation correctness.
4. Run `git diff --check`, review accuracy and audience readability, and summarize changes and validation limitations. Documentation-only work does not need application tests. Do not commit unless requested.

## 6. Maintain

Update matching documents in the same change as code that alters pipeline stages, routes, limits, configuration, error handling, or integrations (see [documentation instructions](../../instructions/documentation.instructions.md)). Update Implementation references when source files move, and record newly noticed ordering or error-precedence behavior in the notes.

Update only affected sections, keeping diagrams and adjacent prose consistent. Do not rewrite docs for behavior-preserving refactors or create alternate summaries. This repository-local workflow runs on demand and does not require a personal skill or CI service.
