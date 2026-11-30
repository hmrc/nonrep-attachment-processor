FROM 979211549557.dkr.ecr.eu-west-2.amazonaws.com/dhi/amazoncorretto:21.0.13.1.2-debian13-dev AS builder
COPY target/scala-3.8.4/attachment-processor.jar /tmp/attachment-processor.jar
RUN cd /tmp && jar xf attachment-processor.jar cacert
RUN keytool -importkeystore -srckeystore /tmp/cacert -destkeystore /usr/lib/jvm/java-21-amazon-corretto/lib/security/cacerts --srcstorepass changeit -deststorepass changeit

FROM 979211549557.dkr.ecr.eu-west-2.amazonaws.com/dhi/amazoncorretto:21.0.13.1.2
ENV TZ=Europe/London
COPY --from=builder /usr/lib/jvm/java-21-amazon-corretto/lib/security/cacerts /usr/lib/jvm/java-21-amazon-corretto/lib/security/cacerts
COPY target/scala-3.8.4/attachment-processor.jar /bin/attachment-processor.jar
ENTRYPOINT ["java", "-jar", "/bin/attachment-processor.jar"]