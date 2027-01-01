#!/bin/bash -e

# The exact version for new projects is in generator/build.gradle.kts
# Used by the sourced script
# shellcheck disable=SC2034
grailsJavaVersion="21"

source "${cosysesPath}/Grails/install-base.sh"
