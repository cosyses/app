#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
javaFramework="Helidon"
javaFrameworkVersion="21"
javaFrameworkRelease="4.1.7"
frameworkName="helidon"
}

source "${cosysesPath}/Java/web/install-base.sh"
