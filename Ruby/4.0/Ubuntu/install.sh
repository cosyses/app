#!/bin/bash -e

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Builds Ruby 4.0 from the official source release (checksum-verified) and installs it to /usr/local with gem and bundle,
next to a Ruby of the Ubuntu packages. The compiler and headers stay installed, gems with native extensions need them.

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

rubyVersion="4.0.10"
rubyChecksum="1537f7a6003c436546ecab6b48b6e7725a9af2328f45a8af7f42f41c5df90ab8"

source "${cosysesPath}/Ruby/Ubuntu/source/install-base.sh"
