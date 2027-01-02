#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
javaFramework="Ktor"
javaFrameworkVersion="17"
javaFrameworkLanguage="Kotlin"
javaFrameworkRelease="3.0.3"
frameworkName="ktor"
# Ktor's demo is written in Kotlin
sharedDemo="no"
# Ktor 3.0 brings a Netty with known vulnerabilities, but works with the newest one of the same line
javaProjectChanges=(
  'build.gradle.kts s,^( *)(implementation\(platform\("io\.ktor:ktor-bom.*)$,\1\2\n\1// Newer than that of Ktor because of security fixes\n\1implementation(platform("io.netty:netty-bom:4.1.142.Final")),'
)
}

source "${cosysesPath}/Java/web/install-base.sh"
