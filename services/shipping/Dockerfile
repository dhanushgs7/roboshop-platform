# Builds the pinned Apache-2.0 upstream Robot Shop Java Shipping application.
FROM maven:3.9-eclipse-temurin-8 AS build
WORKDIR /src
COPY pom.xml .
RUN mvn -B dependency:resolve
COPY src src
RUN mvn -B package

FROM eclipse-temurin:8-jre
WORKDIR /opt/shipping
COPY --from=build --chown=10001:10001 /src/target/shipping-1.0.jar shipping.jar
USER 10001:10001
EXPOSE 8080
ENTRYPOINT ["java","-Xms128m","-Xmx512m","-jar","shipping.jar"]
