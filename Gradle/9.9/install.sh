#!/bin/bash -e

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Installs Gradle 9.9 (the official binary distribution, checksum-verified) to /opt/gradle/<version> and links gradle to
/usr/local/bin. Needs Java (e.g. cosyses Java 25).

OPTIONS:
  --help  Show this message

Example: ${scriptFileName}
EOF
}

if [[ -z "${cosysesPath}" ]]; then
  >&2 echo "No cosyses path exported!"
  echo ""
  exit 1
fi

source "${cosysesPath}/prepare-parameters.sh"

gradleVersion="9.9.4"
gradleChecksum="b2e9488498a2495d12f499d55c9a16fc48b1961ef051d384e13276e333de9f9b"

source "${cosysesPath}/Gradle/install-base.sh"
