#!/bin/bash -e

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Installs Rust 1.100 (the official standalone installer, checksum-verified: rustc, cargo, rustfmt, clippy) to
/usr/local, with gcc as its linker.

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

rustVersion="1.100.1"
rustChecksumAmd64="cf0d1dc00dbccc0bc63ec0bdb3da8bafe3e969cb3fbfa36dc5e6205467a50fea"
rustChecksumArm64="480fe52727ce7372f0b2597c24e462bb3f25d1dc534a05c3e003cf7254e69153"

source "${cosysesPath}/Rust/Ubuntu/install-base.sh"
