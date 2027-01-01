val frameworkVersion = "7.3.0"

plugins {
    java
    application
}

dependencies {
    implementation("io.javalin:javalin:$frameworkVersion")
    runtimeOnly("ch.qos.logback:logback-classic:1.5.37")
}

application {
    mainClass = "app.App"
}
