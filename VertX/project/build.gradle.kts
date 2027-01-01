val frameworkVersion = "5.2.5"

plugins {
    java
    application
}

dependencies {
    implementation(platform("io.vertx:vertx-stack-depchain:$frameworkVersion"))
    implementation("io.vertx:vertx-web")
    runtimeOnly("ch.qos.logback:logback-classic:1.5.37")
}

application {
    mainClass = "app.App"
}
