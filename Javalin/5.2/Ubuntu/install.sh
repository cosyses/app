#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
javaFramework="Javalin"
javaFrameworkVersion="17"
javaFrameworkRelease="5.2.0"
# Routes are added in another way
javaProjectSuffix="6.4"
frameworkName="javalin"
frameworkPort="7070"
}

source "${cosysesPath}/Java/web/install-base.sh"
