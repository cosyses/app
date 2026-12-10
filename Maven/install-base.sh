#!/bin/bash -e

# Installs the official Apache Maven binary archive, checked against its SHA-512, to /opt/maven/<version> and links mvn
# to /usr/local/bin. Distribution-independent (needs curl, tar, sha512sum); Maven itself needs a Java runtime.
# Set by the version's wrapper: mavenVersion (the full release, e.g. 3.9.16), mavenChecksum.

if [[ -z "${mavenVersion}" ]] || [[ -z "${mavenChecksum}" ]]; then
  >&2 echo "No Maven version and checksum set!"
  exit 1
fi

if ! command -v java >/dev/null 2>&1; then
  >&2 echo "Maven needs Java, install it first (e.g. cosyses Java 25)"
  exit 1
fi

mavenPath="/opt/maven/${mavenVersion}"

if [[ -x "${mavenPath}/bin/mvn" ]]; then
  echo "Maven ${mavenVersion} already installed"
else
  mavenFile=$(mktemp)
  echo "Downloading Maven ${mavenVersion}"
  curl -Lsf "https://archive.apache.org/dist/maven/maven-3/${mavenVersion}/binaries/apache-maven-${mavenVersion}-bin.tar.gz" -o "${mavenFile}"
  echo "Verifying checksum of: apache-maven-${mavenVersion}-bin.tar.gz"
  echo "${mavenChecksum}  ${mavenFile}" | sha512sum --check --strict

  echo "Installing Maven ${mavenVersion}"
  mkdir -p "${mavenPath}"
  tar -C "${mavenPath}" --strip-components=1 -xzf "${mavenFile}"
  rm -f "${mavenFile}"
fi

ln -sf "${mavenPath}/bin/mvn" /usr/local/bin/mvn
mvn --version
