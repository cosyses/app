val frameworkVersion = "5.0.3"

plugins {
    java
    application
}

dependencies {
    implementation(platform("io.dropwizard:dropwizard-bom:$frameworkVersion"))
    implementation("io.dropwizard:dropwizard-core")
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
    val framework = mapOf("frameworkName" to "Dropwizard", "frameworkVersion" to frameworkVersion)
    inputs.properties(framework)
    filesMatching("framework.properties") {
        expand(framework)
    }
}

tasks.test {
    useJUnitPlatform()
}
