val frameworkVersion = "5.0.3"

plugins {
    java
    application
}

dependencies {
    implementation(platform("io.dropwizard:dropwizard-bom:$frameworkVersion"))
    implementation("io.dropwizard:dropwizard-core")
}

application {
    mainClass = "app.App"
}
