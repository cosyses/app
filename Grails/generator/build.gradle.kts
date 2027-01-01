// Downloads the generator of Grails, which creates projects for its own version
plugins {
    java
}

repositories {
    mavenCentral()
}

dependencies {
    runtimeOnly("org.apache.grails.forge:grails-forge-cli:8.1.1")
}

tasks.register<Copy>("generator") {
    from(configurations.runtimeClasspath)
    into("libs")
}
