#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
javaFramework="http4k"
javaFrameworkVersion="17"
javaFrameworkLanguage="Kotlin"
javaFrameworkRelease="5.43.0.0"
frameworkName="http4k"
frameworkOutdated="http4k 5.43"
}

source "${cosysesPath}/Java/web/install-base.sh"
