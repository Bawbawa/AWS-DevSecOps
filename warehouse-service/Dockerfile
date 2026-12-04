FROM eclipse-temurin:25-jdk AS builder

WORKDIR /app

COPY mvnw .
COPY .mvn/ .mvn/
COPY pom.xml .

RUN echo "=== WRAPPER DIAGNOSTICS ===" && \
    ls -la .mvn/wrapper/ && \
    echo "=== PROPERTIES ===" && \
    cat -A .mvn/wrapper/maven-wrapper.properties && \
    echo "=== DISTRIBUTION URL PARSING ===" && \
    grep -n "distributionUrl" mvnw

RUN chmod +x ./mvnw && ./mvnw dependency:go-offline -B

COPY src src

RUN ./mvnw clean package -DskipTests

FROM eclipse-temurin:25-jre-alpine

WORKDIR /app

COPY --from=builder /app/target/*.jar app.jar


EXPOSE 8080

ENTRYPOINT ["java", "-jar", "app.jar"]