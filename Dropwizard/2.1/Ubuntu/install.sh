#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
javaFramework="Dropwizard"
javaFrameworkVersion="17"
javaFrameworkRelease="2.1.12"
javaVariables="A new project also reads ADMIN_PORT, the port of its metrics and health
checks on 127.0.0.1 (default: 8081)."
frameworkName="dropwizard"
# Before the packages of Java EE moved to jakarta
javaProjectChanges=(
  "src/main/java/app/App.java s/io\.dropwizard\.core\./io.dropwizard./; s/jakarta\.ws/javax.ws/"
  "src/main/java/app/NoteResource.java s/jakarta\.ws/javax.ws/"
  # Dropwizard 2 needs SLF4J 1, newer versions of the connection pool bring SLF4J 2
  "build.gradle.kts s/HikariCP:7\.1\.0/HikariCP:4.0.3/"
)
}

source "${cosysesPath}/Java/web/install-base.sh"
