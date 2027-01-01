#!/bin/bash -e

# The exact version for new projects is in project/build.gradle.kts and demo/build.gradle.kts
# Used by the sourced script
# shellcheck disable=SC2034
{
javaFramework="Javalin"
javaFrameworkVersion="17"
frameworkName="javalin"
frameworkPort="7070"
}

source "${cosysesPath}/Java/web/install-base.sh"
