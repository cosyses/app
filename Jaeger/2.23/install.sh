#!/bin/bash -e

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Installs Jaeger 2.23 (the official release binary, checksum-verified) to /usr/local/bin/jaeger and sets it up as an
all-in-one server that keeps its traces in memory: OTLP on 4317 (gRPC) and 4318 (HTTP), the web UI on 16686. In
containers of the cosyses images it starts with the container, elsewhere with: jaeger-start

OPTIONS:
  --help         Show this message
  --bindAddress  Bind address, default: 127.0.0.1 or 0.0.0.0 if docker environment

Example: ${scriptFileName} --bindAddress 0.0.0.0
EOF
}

bindAddress=

if [[ -z "${cosysesPath}" ]]; then
  >&2 echo "No cosyses path exported!"
  echo ""
  exit 1
fi

source "${cosysesPath}/prepare-parameters.sh"

jaegerVersion="2.23.0"
jaegerChecksumAmd64="4b7bd152ed31d2205e4e73b873d289c61cd3fabaecc86443070143448d40b753"
jaegerChecksumArm64="cae0446021462a6da5e1dc2663d047450cb5974e4e398886d2adcaca05d26ab7"

source "${cosysesPath}/Jaeger/install-base.sh"
