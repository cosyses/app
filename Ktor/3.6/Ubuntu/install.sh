#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
javaFramework="Ktor"
javaFrameworkVersion="17"
javaFrameworkLanguage="Kotlin"
frameworkName="ktor"
# Ktor's demo is written in Kotlin
sharedDemo="no"
}

source "${cosysesPath}/Java/web/install-base.sh"
