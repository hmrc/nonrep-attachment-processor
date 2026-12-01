---
description: "Use when changing routes, attachment limits, processing flows, config, or backend integration so the service documentation stays in sync."
applyTo: "src/main/scala/uk/gov/hmrc/nonrep/attachment/**/{Routes,Flows,AttachmentProcessor,ProcessorConfig}.scala,src/main/resources/application.conf,documentation/**"
---

# Keep documentation in sync

The documents in [documentation/](../../documentation) describe the attachment-processing API, processing flow and service dependencies.

When asked to create service documentation, create or update only:

- One Markdown flowchart file per API, with Mermaid embedded in the file.
- `documentation/microservice-dependencies.md`, with the Mermaid dependency architecture embedded.
- `documentation/specs/openapi.yaml`, with management endpoint specifications.
- `documentation/specs/attachment-bundle.yaml`, with the attachment bundle schema.

Do not create any other documentation files, including separate Mermaid sources, indexes, summaries or ADRs. Reuse existing files rather than duplicating them.

When your change alters any of the following, update the matching document in the same change:

| Change | Update |
|---|---|
| Routes, headers or responses in `Routes.scala` | Relevant flowchart notes and OpenAPI specification |
| Processing stages in `Flows.scala` or `AttachmentProcessor.scala` | Relevant API flowcharts and attachment bundle schema |
| Supported formats, limits or processing configuration | Relevant API flowcharts, behaviour notes, OpenAPI specification and attachment bundle schema |
| New downstream or upstream services | Microservice dependency document |

Never copy API credentials, bucket names, service URLs, or other secret or environment-specific values from `application.conf` into documentation.
