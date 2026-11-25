# Microservice Architecture - Attachment Processor

## Purpose

The **Attachment Processor** consumes queued attachment jobs, signs their contents, archives the resulting bundles, and updates the Metastore.

## Diagram

```mermaid
flowchart LR
    subgraph Service["Attachment Processor Service"]
        AP["Attachment Processor"]
    end

    subgraph Dependencies["External services and storage"]
        SQS["AWS SQS<br/>Job queue"]
        S3["AWS S3<br/>Original bundles"]
        SIG["Signatures service"]
        GLACIER["AWS Glacier<br/>Archive storage"]
        ES["Metastore<br/>Attachment records"]
    end

    AP -->|Receive and delete jobs| SQS
    AP -->|Download and remove originals| S3
    AP -->|Sign attachment and metadata| SIG
    AP -->|Archive signed bundles| GLACIER
    AP -->|Record archive references| ES
```

Arrows show which external service the processor uses, not the order of processing.

## Interfaces and responsibilities

| Dependency | Role |
|---|---|
| AWS SQS | Supplies attachment processing jobs; the processor polls the queue and deletes messages according to processing outcomes. |
| AWS S3 | Holds original attachment bundles for download and subsequent cleanup. |
| Signatures service | Signs attachment content and metadata. |
| AWS Glacier | Archives signed bundles. |
| Elasticsearch (Metastore) | Stores attachment metadata and archive references. |

AWS SQS is the job queue, AWS S3 is object storage, and AWS Glacier is archive storage. Metadata is descriptive information about an attachment; the Metastore stores that information and the archive reference.

## Boundaries

The service provides monitoring information, error logs, health checks, and version checks. Jobs arrive through the queue rather than a user-facing submission interface.

For processing order, error handling, and acknowledgement behavior, see the [processor flowchart](./processor-flowchart.md).

## Implementation references

- [Service startup](../src/main/scala/uk/gov/hmrc/nonrep/attachment/server/NonrepMicroservice.scala)
- [Configuration](../src/main/scala/uk/gov/hmrc/nonrep/attachment/server/ServiceConfig.scala)
- [SQS client](../src/main/scala/uk/gov/hmrc/nonrep/attachment/service/Queue.scala)
- [S3 client](../src/main/scala/uk/gov/hmrc/nonrep/attachment/service/Storage.scala)
- [Glacier client](../src/main/scala/uk/gov/hmrc/nonrep/attachment/service/Glacier.scala)
- [Signing client](../src/main/scala/uk/gov/hmrc/nonrep/attachment/service/Sign.scala)
- [Metastore client](../src/main/scala/uk/gov/hmrc/nonrep/attachment/service/Update.scala)
