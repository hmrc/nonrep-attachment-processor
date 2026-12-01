FROM 979211549557.dkr.ecr.eu-west-2.amazonaws.com/dhi/amazoncorretto:21.0.13.1.2-debian13-dev AS builder

FROM 979211549557.dkr.ecr.eu-west-2.amazonaws.com/dhi/amazoncorretto:21.0.13.1.2
ENV TZ=Europe/London
COPY target/scala-3.8.4/attachment-processor.jar /bin/attachment-processor.jar
ENTRYPOINT ["java", "-jar", "/bin/attachment-processor.jar"]