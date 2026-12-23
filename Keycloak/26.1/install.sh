#!/bin/bash -e

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Installs Keycloak 26.1 (the official archive, checksum-verified) to /opt/keycloak/<version> and links it to
/opt/keycloak/current. Needs Java 17 or 21 (e.g. cosyses Java 17). Run it as a development server with server.sh.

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

keycloakVersion="26.1.0"
keycloakChecksum="10df73d2b533c241c799a1fa8e0de731db9229a71c2c06390eb3e87f54de63c7"

source "${cosysesPath}/Keycloak/install-base.sh"
