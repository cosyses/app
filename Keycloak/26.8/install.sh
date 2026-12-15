#!/bin/bash -e

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Installs Keycloak 26.8 (the official archive, checksum-verified) to /opt/keycloak/<version> and links it to
/opt/keycloak/current. Needs Java (e.g. cosyses Java 25). Run it as a development server with server.sh.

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

keycloakVersion="26.8.3"
keycloakChecksum="93c1f35fe34d210332c54f16ce7feb6e01b4da456baa5d6700d18125b98e2641"

source "${cosysesPath}/Keycloak/install-base.sh"
