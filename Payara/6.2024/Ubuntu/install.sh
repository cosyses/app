#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
payaraJavaVersion="17"
frameworkOutdated="Payara 6.2024"
jakartaVersion="10"
javaProjectChanges=(
  "pom.xml s,(<payara\.version>)[^<]+,\16.2024.12,; s,(<maven\.compiler\.release>)[^<]+,\117,"
  # EclipseLink 4 does not know Instant yet and sends it as bytes
  "src/main/java/app/Note.java s/Instant\.now\(\)/OffsetDateTime.now(ZoneOffset.UTC)/; s/Instant/OffsetDateTime/"
)
}

source "${cosysesPath}/Payara/install-base.sh"
