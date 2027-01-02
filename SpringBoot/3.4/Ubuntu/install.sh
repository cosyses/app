#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
springBootVersion="3.4"
springBootJavaVersion="17"
# The generator of Spring only creates projects for supported versions, so the pom.xml is an own one
springBootProjectSuffix="3.4"
frameworkOutdated="Spring Boot 3.4"
}

source "${cosysesPath}/SpringBoot/install-base.sh"
