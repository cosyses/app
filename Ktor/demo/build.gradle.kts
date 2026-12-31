val ktorVersion = "3.6.3"

plugins {
    kotlin("jvm") version "2.5.0"
    application
}

dependencies {
    implementation(platform("io.ktor:ktor-bom:$ktorVersion"))
    implementation("io.ktor:ktor-server-netty")
    implementation("io.ktor:ktor-server-config-yaml")
    implementation("io.ktor:ktor-server-html-builder")
    implementation("ch.qos.logback:logback-classic:1.5.37")
    implementation("com.zaxxer:HikariCP:7.1.0")
    runtimeOnly("org.postgresql:postgresql:42.7.13")
    runtimeOnly("com.h2database:h2:2.5.250")

    testImplementation("io.ktor:ktor-server-test-host")
    testImplementation(kotlin("test"))
}

application {
    mainClass = "io.ktor.server.netty.EngineMain"
}

// Ktor does not know its version
tasks.processResources {
    inputs.property("ktorVersion", ktorVersion)
    filesMatching("version.properties") {
        expand("ktorVersion" to ktorVersion)
    }
}

tasks.test {
    useJUnitPlatform()
}
