# Attachment Processor Flow

## Purpose

The **Attachment Processor** takes attachment jobs from a queue, signs the attachment and its descriptive information, archives the signed bundle, and records where it is stored.

An attachment **bundle** is a ZIP file containing the attachment and its **metadata** (descriptive information). **AWS SQS** holds queued jobs, **AWS S3** holds original bundles, **AWS Glacier** stores archived bundles, and the **Metastore** records metadata and archive references.

## Successful flow

The diagram shows the successful path grouped into four phases. Error outcomes and queued job deletion are explained below.

```mermaid
flowchart TD
    subgraph Receive["1. Receive"]
        direction LR
        poll["Receive job from queue"] --> parse["Read job details<br/>and bundle reference"]
        parse --> download["Download original bundle<br/>from S3"]
    end

    subgraph Transform["2. Transform"]
        direction LR
        unpack["Unpack bundle"] --> signAttachment["Sign attachment"]
        unpack --> signMetadata["Sign metadata"]
        signAttachment --> signed["Both signatures complete"]
        signMetadata --> signed
        signed --> repack["Create signed bundle"]
    end

    subgraph Store["3. Store and finalise"]
        direction LR
        archive["Archive signed bundle<br/>in Glacier"] --> index["Update Metastore"]
        index --> deleteMessage["Delete SQS message"]
        deleteMessage --> deleteBundle["Delete original bundle<br/>from S3"]
    end

    subgraph Report["4. Report"]
        direction LR
        duration["Record processing time"] --> result["Record successful outcome"]
    end

    download --> unpack
    repack --> archive
    deleteBundle --> duration
```

## Checks and outcomes

The steps below follow processing order. Attachment and metadata signing run in parallel.

| Step | Action or check | Successful outcome |
|---|---|---|
| 1. Receive job | Read a job from the queue. | A job is available for processing. |
| 2. Read job details | Read the message and its reference to the original bundle. | The bundle to download is identified. |
| 3. Download | Retrieve the referenced bundle from S3. | The original bundle is available. |
| 4. Unpack | Extract the required attachment and metadata; report a failure if either cannot be read or is missing. | Both contents are ready for signing. |
| 5. Sign | Sign the attachment and metadata in parallel; both must succeed. | Both signed contents are available. |
| 6. Create bundle | Package the signed contents into a new bundle. | The signed bundle is ready for archiving. |
| 7. Archive | Store the signed bundle in Glacier. | An archive reference is returned. |
| 8. Update Metastore | Record attachment metadata and the archive reference. | The archived attachment is recorded. |
| 9. Delete queued job | Remove the job after the Metastore update succeeds. | The queued job is deleted. |
| 10. Clean up original | Remove the original S3 bundle after the queued job is deleted. | The original bundle is removed. |
| 11. Report | Record elapsed processing time and log completion. | Successful processing is recorded. |

On the successful path, queue deletion follows the Metastore update. The service also attempts queue deletion for unreadable job messages or failed bundle downloads, as shown below.

## Error Flows

The following diagram shows handled failures separately from the successful path. A failed job does not continue through later processing steps that need its successful result.

```mermaid
flowchart TD
    pollFailure["Cannot receive jobs"] --> noJob["No received job to delete"]
    noJob --> report["Record error in logs"]

    parseFailure["Cannot read job details"] --> deleteInput["Attempt to delete queued job"]
    downloadFailure["Cannot download original bundle"] --> deleteInput
    deleteInput -->|Delete succeeds| report
    deleteInput -->|Delete fails| inputDeleteFailure["Record queue deletion failure"]
    inputDeleteFailure --> report

    processingFailure["Unpacking, signing, bundle creation,<br/>archiving, or Metastore update fails"] --> leaveMessage["Keep queued job<br/>and skip original bundle cleanup"]
    leaveMessage --> report

    queueDeleteFailure["Queue deletion fails<br/>after Metastore update"] --> skipCleanup["Skip original bundle cleanup"]
    skipCleanup --> report

    bundleDeleteFailure["Original bundle cleanup fails<br/>after queued job was deleted"] --> report
```

### Error outcomes

| Failure point | Queued job outcome | Other consequences |
|---|---|---|
| Receiving jobs | No received job is available to delete. | The handled error is logged. |
| Reading job details or downloading the original bundle | The service attempts to delete the queued job. | Processing stops for that job; original bundle cleanup is skipped. Queue deletion can itself fail. |
| Unpacking, signing, bundle creation, archiving, or Metastore update | The service does not delete the queued job. | Later processing steps are skipped and the error is logged. |
| Queue deletion after Metastore update | Successful deletion is not confirmed. | The archive and Metastore update have completed; original bundle cleanup is skipped. |
| Original bundle cleanup | The queued job has already been deleted. | The archive and Metastore update have completed; the cleanup failure is logged. |

## Behaviour notes

- A failed job is not always retained: unreadable messages and failed downloads request queue deletion.
- A job that is not deleted may become available again, depending on queue settings. This is not a guarantee of successful retry.
- Processing time is recorded only after the successful path, including cleanup, completes.
- Completed actions are not automatically undone. For example, if the Metastore update fails after archiving, the archive has already been created.
- The processor logs handled errors; it does not itself move failed jobs to a separate failure queue. Unexpected failures that stop processing are reported separately.

### Service visibility

Health checks indicate whether attachment processing is still running; version checks identify the deployed service version. These checks do not prove that every job succeeded or that every dependency is available.

For the service's external relationships, see [microservice dependencies](./microservice-dependencies.md). Development and test commands are in the [README](../README.md).

## Implementation references

- [Processor pipeline](../src/main/scala/uk/gov/hmrc/nonrep/attachment/service/Processor.scala)
- [SQS parsing and acknowledgement](../src/main/scala/uk/gov/hmrc/nonrep/attachment/service/Queue.scala)
- [S3 download and cleanup](../src/main/scala/uk/gov/hmrc/nonrep/attachment/service/Storage.scala)
- [Bundle processing](../src/main/scala/uk/gov/hmrc/nonrep/attachment/service/Bundle.scala)
- [Signing](../src/main/scala/uk/gov/hmrc/nonrep/attachment/service/Sign.scala)
- [Archive upload](../src/main/scala/uk/gov/hmrc/nonrep/attachment/service/Glacier.scala)
- [Metastore update](../src/main/scala/uk/gov/hmrc/nonrep/attachment/service/Update.scala)
- [Application sink](../src/main/scala/uk/gov/hmrc/nonrep/attachment/server/NonrepMicroservice.scala)
