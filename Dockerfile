FROM 979211549557.dkr.ecr.eu-west-2.amazonaws.com/dhi/amazoncorretto:21.0.12.8.1-debian13-dev AS builder
COPY cip-audit-endpoint-ca.crt.pem /tmp/cip-audit-endpoint-ca.crt.pem
RUN keytool -noprompt -import -trustcacerts -alias cip-audit-endpoint-ca -file /tmp/cip-audit-endpoint-ca.crt.pem -keystore /usr/lib/jvm/java-21-amazon-corretto/lib/security/cacerts -storepass changeit

FROM 979211549557.dkr.ecr.eu-west-2.amazonaws.com/dhi/amazoncorretto:21.0.12.8.1
ENV TZ=Europe/London
COPY --from=builder /usr/lib/jvm/java-21-amazon-corretto/lib/security/cacerts /usr/lib/jvm/java-21-amazon-corretto/lib/security/cacerts
COPY target/scala-3.8.3/attachment-processor.jar /bin/attachment-processor.jar
ENTRYPOINT [ "java", "-jar", "/bin/attachment-processor.jar" ]
