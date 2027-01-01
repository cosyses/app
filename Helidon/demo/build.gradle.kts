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
    implementation("com.zaxxer:HikariCP:7.1.0")
    runtimeOnly("org.postgresql:postgresql:42.7.13")
    runtimeOnly("com.h2database:h2:2.5.250")

    testImplementation(platform("org.junit:junit-bom:6.1.3"))
    testImplementation("org.junit.jupiter:junit-jupiter")
    testRuntimeOnly("org.junit.platform:junit-platform-launcher")
}

application {
    mainClass = "app.App"
}

// The page shows the version
tasks.processResources {
    val framework = mapOf("frameworkName" to "Helidon", "frameworkVersion" to frameworkVersion)
    inputs.properties(framework)
    filesMatching("framework.properties") {
        expand(framework)
    }
}

tasks.test {
    useJUnitPlatform()
}
