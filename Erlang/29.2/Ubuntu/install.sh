#!/bin/bash -e

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Installs Erlang/OTP 29.2 (the build of the Hex team for this Ubuntu release, checksum-verified) to
/usr/local/lib/erlang and links erl, erlc, escript, epmd and the other programs to /usr/local/bin.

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

erlangVersion="29.2.1"
# The builds and checksums differ per Ubuntu release: https://builds.hex.pm/builds/otp/<architecture>/ubuntu-<release>/builds.txt
erlangBuildRelease="22.04"
erlangChecksumAmd64="b13ca3289953306d8e1969144502fa97e92c87c9d72b0d8401730206be7fcadb"
erlangChecksumArm64="49297eff8170789f7cfe803b897701cbf0b99de2d999ca743fde54c0a3ccb161"

source "${cosysesPath}/Erlang/Ubuntu/install-base.sh"
