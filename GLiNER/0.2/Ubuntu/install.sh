#!/bin/bash -e

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Installs GLiNER 0.2 (the Python library for named entity recognition with freely chosen labels) with the CPU build of
PyTorch into its own Python environment at /opt/gliner/0.2.30 and creates /usr/local/bin/gliner-python to run Python
in it.
Serve a model over HTTP with: cosyses GLiNER 0.2 server.sh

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

glinerVersion="0.2.30"
glinerTorchVersion="2.15.0"
glinerTransformersVersion="4.57.6"
glinerProtobufVersion="7.36.2"

source "${cosysesPath}/GLiNER/Ubuntu/install-base.sh"
