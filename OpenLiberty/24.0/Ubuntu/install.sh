#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
openLibertyJavaVersion="17"
frameworkOutdated="Open Liberty 24.0"
jakartaVersion="10"
javaProjectChanges=(
  "pom.xml s,26\.0\.0\.11,24.0.0.12,"
  "src/main/liberty/config/server.xml s/webProfile-11\.0/webProfile-10.0/"
  # EclipseLink 4 does not know Instant yet and sends it as bytes
  "src/main/java/app/Note.java s/Instant\.now\(\)/OffsetDateTime.now(ZoneOffset.UTC)/; s/Instant/OffsetDateTime/"
)
}

source "${cosysesPath}/OpenLiberty/install-base.sh"
