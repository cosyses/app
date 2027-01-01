val frameworkVersion = "6.61.0.0"

plugins {
    kotlin("jvm") version "2.5.0"
    application
}

dependencies {
    implementation(platform("org.http4k:http4k-bom:$frameworkVersion"))
    implementation("org.http4k:http4k-core")
    implementation("org.http4k:http4k-server-jetty")
    runtimeOnly("ch.qos.logback:logback-classic:1.5.37")
}

application {
    mainClass = "app.App"
}
