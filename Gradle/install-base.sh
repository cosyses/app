#!/bin/bash -e

# Installs the official Gradle binary distribution, checked against its SHA-256, to /opt/gradle/<version> and links
# gradle to /usr/local/bin. Distribution-independent (needs curl, sha256sum and unzip, which it installs if missing);
# Gradle itself needs a Java runtime.
# Set by the version's wrapper: gradleVersion (the full release, e.g. 9.9.4), gradleChecksum.

if [[ -z "${gradleVersion}" ]] || [[ -z "${gradleChecksum}" ]]; then
  >&2 echo "No Gradle version and checksum set!"
  exit 1
fi

if ! command -v java >/dev/null 2>&1; then
  >&2 echo "Gradle needs Java, install it first (e.g. cosyses Java 25)"
  exit 1
fi

gradlePath="/opt/gradle/${gradleVersion}"

if [[ -x "${gradlePath}/bin/gradle" ]]; then
  echo "Gradle ${gradleVersion} already installed"
else
  if ! command -v unzip >/dev/null 2>&1; then
    update-packages
    install-package unzip
  fi

  gradleFile=$(mktemp)
  gradleExtractPath=$(mktemp -d)
  echo "Downloading Gradle ${gradleVersion}"
  curl -Lsf "https://services.gradle.org/distributions/gradle-${gradleVersion}-bin.zip" -o "${gradleFile}"
  echo "Verifying checksum of: gradle-${gradleVersion}-bin.zip"
  echo "${gradleChecksum}  ${gradleFile}" | sha256sum --check --strict

  echo "Installing Gradle ${gradleVersion}"
  unzip -q "${gradleFile}" -d "${gradleExtractPath}"
  mkdir -p /opt/gradle
  mv "${gradleExtractPath}/gradle-${gradleVersion}" "${gradlePath}"
  rm -rf "${gradleFile}" "${gradleExtractPath}"
fi

ln -sf "${gradlePath}/bin/gradle" /usr/local/bin/gradle
gradle --version
