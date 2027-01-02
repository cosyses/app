#!/bin/bash -e

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Installs Rust 1.87 (the official standalone installer, checksum-verified: rustc, cargo, rustfmt, clippy) to
/usr/local, with gcc as its linker. It replaces another Rust in this directory. Newer versions do not compile some older
software, e.g. Tauri 1.2.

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

rustVersion="1.87.0"
rustChecksumAmd64="9720bf4ffdd5e6112f8fc93a645d50bfdc64f95cb76d41561be196e1721b4b69"
rustChecksumArm64="0bd04d32129f03465c1d2cae66f99d8c1c6d33c070b0e19b80a66b2b31ae6b9e"

source "${cosysesPath}/Rust/Ubuntu/install-base.sh"
