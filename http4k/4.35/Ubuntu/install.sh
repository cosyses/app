#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
javaFramework="http4k"
javaFrameworkVersion="17"
javaFrameworkLanguage="Kotlin"
javaFrameworkRelease="4.35.4.0"
frameworkName="http4k"
}

source "${cosysesPath}/Java/web/install-base.sh"
