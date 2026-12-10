# Microservice dependencies

## Purpose

Shows who calls `attachment-processor` and which systems it depends on, based only on what this repository shows. Read left to right: callers, this service, then its dependencies. Arrow labels describe the purpose of each link, not the order of processing.

## Diagram

```mermaid
flowchart LR
    subgraph callers["Upstream callers"]
        orchestrator["NRS orchestrator"]
        scheduler["Job scheduler"]
    end

    processor["Attachment Processor"]
    
    subgraph aws["AWS eu-west-2"]
        sqs[("Amazon SQS<br/>job queue")]
        s3[("Amazon S3<br/>attachment bundles")]
        glacier[("AWS Glacier<br/>archive storage")]
    end

    subgraph external["External services"]
        sig["Digital Signatures service"]
        metastore["Metastore<br/>(Elasticsearch)"]
    end

    orchestrator -->|"Submit attachment jobs"| sqs
    scheduler -->|"Trigger batch processing"| sqs
    processor -->|"Poll and delete messages"| sqs
    processor -->|"Download and delete bundles"| s3
    processor -->|"Sign attachment and metadata"| sig
    processor -->|"Archive signed bundles"| glacier
    processor -->|"Record archive references"| metastore
```

## Interfaces and responsibilities

| From | To | Purpose |
| --- | --- | --- |
| NRS orchestrator | Amazon SQS | Submits attachment processing jobs with bundle reference and metadata. |
| Job scheduler | Amazon SQS | Triggers batch processing of queued jobs. |
| Attachment Processor | Amazon SQS | Polls for jobs and deletes messages according to processing outcomes (success or error). |
| Attachment Processor | Amazon S3 | Downloads original attachment bundles and deletes them after successful archival. |
| Attachment Processor | Digital Signatures service | Signs the attachment content and metadata using configured CAdES profile. |
| Attachment Processor | AWS Glacier | Archives the signed bundle and stores the archive ID in the message outcome. |
| Attachment Processor | Metastore | Records attachment metadata and archive references for retrieval and compliance. |

## Boundaries

- Job distribution is handled by upstream systems (orchestrator and scheduler). This service only consumes from the queue.
- Signing is delegated to the Digital Signatures service; this service does not perform cryptographic operations.
- Storage, archival and metadata management are handled by AWS services and the Metastore; this service does not store data durably except during active processing.
- Validation, bundle unpacking, parallel signing, and metrics collection all happen inside this service. They are not separate microservices.
- Nothing in this repository reads from Glacier or the Metastore, so no consumption of those services is assumed.
- For step-by-step behaviour, error handling and processing order, see the [processor flowchart](./processor-flowchart.md).

## Technical details

For developers and operations.

- Queue: `<env>-nonrep-attachment-jobs`. S3 bucket: `<env>-nonrep-attachment-storage`. Glacier vault: `<env>-nonrep-attachment-archive`. Signing profile: configured via `attachment-processor.signatures.signing-profile` (default: `cades-t`).
- Job processing happens in batches. Configuration: `maxBatchSize`, `waitTimeSeconds`, `messagesPerSecond` from `attachment-processor.system-params`.
- Parallel processing: attachment and metadata signing run concurrently; signed content is bundled together before archival.
- The signed bundle ZIP contains: `attachment.data`, `signed-attachment.p7m`, `metadata.json`, `signed-metadata.p7m`.
- Routes: `/attachment-processor/ping`, `/ping`, `/attachment-processor/version`, `/version`, `/metrics` (Prometheus).
- AWS access uses the default credential provider chain.

## Implementation references

- [HTTP routes and health checks](../src/main/scala/uk/gov/hmrc/nonrep/attachment/server/Routes.scala)
- [Startup and pipeline initialization](../src/main/scala/uk/gov/hmrc/nonrep/attachment/server/NonrepMicroservice.scala)
- [Processing pipeline and error handling](../src/main/scala/uk/gov/hmrc/nonrep/attachment/service/Processor.scala)
- [Service configuration](../src/main/scala/uk/gov/hmrc/nonrep/attachment/server/ServiceConfig.scala)
- [Default configuration](../src/main/resources/application.conf)
- [SQS job queue client](../src/main/scala/uk/gov/hmrc/nonrep/attachment/service/Queue.scala)
- [S3 bundle storage client](../src/main/scala/uk/gov/hmrc/nonrep/attachment/service/Storage.scala)
- [Glacier archive client](../src/main/scala/uk/gov/hmrc/nonrep/attachment/service/Glacier.scala)
- [Digital Signatures service client](../src/main/scala/uk/gov/hmrc/nonrep/attachment/service/Sign.scala)
- [Metastore client](../src/main/scala/uk/gov/hmrc/nonrep/attachment/service/Update.scala)
- [Bundle operations and ZIP utilities](../src/main/scala/uk/gov/hmrc/nonrep/attachment/service/Bundle.scala)
