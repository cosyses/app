#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
javaFramework="Helidon"
javaFrameworkVersion="17"
javaFrameworkRelease="3.1.2"
frameworkName="helidon"
# Its requests are handled with callbacks instead of virtual threads
javaProjectSuffix="3.1"
}

source "${cosysesPath}/Java/web/install-base.sh"
