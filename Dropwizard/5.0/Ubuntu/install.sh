#!/bin/bash -e

# The exact version for new projects is in project/build.gradle.kts and demo/build.gradle.kts
# Used by the sourced script
# shellcheck disable=SC2034
{
javaFramework="Dropwizard"
javaFrameworkVersion="17"
javaVariables="A new project also reads ADMIN_PORT, the port of its metrics and health
checks on 127.0.0.1 (default: 8081)."
frameworkName="dropwizard"
}

source "${cosysesPath}/Java/web/install-base.sh"
