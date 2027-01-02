#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
springFrameworkJavaVersion="17"
frameworkOutdated="Spring Framework 6.2"
# Spring 6 belongs to Jakarta EE 9 and 10, with Tomcat 10.1
javaProjectChanges=(
  "pom.xml s,(<spring\.version>)[^<]+,\16.2.19,; s,(<tomcat\.version>)[^<]+,\110.1.63,"
  "pom.xml s,9\.2\.0\.Final,8.0.6.Final,; /<artifactId>jakarta\.servlet-api</{n; s,6\.1\.0,6.0.0,}; /<artifactId>expressly</{n; s,6\.0\.0,5.0.0,}"
)
}

source "${cosysesPath}/SpringFramework/install-base.sh"
