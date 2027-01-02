#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
wildflyJavaVersion="17"
# It needs the Security Manager, which Java 24 removed
javaNewestVersion="23"
frameworkOutdated="WildFly 34.0"
jakartaVersion="10"
javaProjectChanges=("pom.xml s,(<wildfly\.version>)[^<]+,\134.0.1.Final,")
}

source "${cosysesPath}/WildFly/install-base.sh"
