#!/bin/bash -e

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Installs Bun 1.5 (the official release binary, checksum-verified) to /usr/local/bin, with bunx.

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

bunVersion="1.5.0"
bunChecksumAmd64="a88270d43012c3dd0bf41f1977af753851c383b179c889ae1dba822c43533b8e"
bunChecksumAmd64Baseline="95e57eecbe15d4570b0353bad0e9eee33656c8a4e533aee867781adbe2da701d"
bunChecksumArm64="24f0230bcb70747cf48920197a22ba4e057d67636381a3a764b6a77f7062f159"

source "${cosysesPath}/Bun/Ubuntu/install-base.sh"
