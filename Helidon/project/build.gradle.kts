val frameworkVersion = "4.5.8"

plugins {
    java
    application
}

dependencies {
    implementation(platform("io.helidon:helidon-dependencies:$frameworkVersion"))
    implementation("io.helidon.webserver:helidon-webserver")
    runtimeOnly("ch.qos.logback:logback-classic:1.5.37")
    // Helidon logs with the logger of Java, this passes it on to Logback
    runtimeOnly("org.slf4j:slf4j-jdk-platform-logging:2.0.20")
}

application {
    mainClass = "app.App"
}
