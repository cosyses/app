#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
# Grails 6.2 uses Gradle 7.6, which does not work with Java 20 or newer
grailsJavaVersion="17"
javaNewestVersion="19"
grailsGeneratorVersion="6.2.3"
grailsGeneratorChecksum="ef78a48238629a89d64996367d0424bc872978caf6c23c3cdae92b106e2b1731"
# Grails 6.2 uses Spring 5 and replaces placeholders in settings twice
springEscapes="placeholder-twice"
# The tests download the drivers of the browsers, and that version of the one for Edge, which they do not use, is gone
javaProjectChanges=(
  "build.gradle /^ *edgedriver /d"
)
frameworkOutdated="Grails 6.2"
}

source "${cosysesPath}/Grails/install-base.sh"
