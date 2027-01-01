#!/bin/bash -e

# The exact version for new projects is in project/build.gradle.kts and demo/build.gradle.kts
# Used by the sourced script
# shellcheck disable=SC2034
{
javaFramework="http4k"
javaFrameworkVersion="21"
javaFrameworkLanguage="Kotlin"
frameworkName="http4k"
}

source "${cosysesPath}/Java/web/install-base.sh"
