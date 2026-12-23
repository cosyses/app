#!/bin/bash -e

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Installs Elixir 1.20 (the official precompiled release for Erlang/OTP 29, checksum-verified) to /usr/local/lib/elixir
and links elixir, elixirc, iex and mix to /usr/local/bin. Erlang/OTP 29 has to be installed (cosyses Erlang 29.2).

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

elixirVersion="1.20.5"
elixirOtpRelease="29"
elixirChecksum="f424d6f0bb710a1d4898f2645d8ad6cab3f5eab8d71848c0dda2579d3a8e8a06"

source "${cosysesPath}/Elixir/Ubuntu/install-base.sh"
