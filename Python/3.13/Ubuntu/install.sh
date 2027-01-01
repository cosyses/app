#!/bin/bash -e

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Installs Python 3.13 from the deadsnakes PPA with venv and the headers for building packages, next to the Python of
Ubuntu (3.10 in 22.04, 3.12 in 24.04, 3.14 in 26.04), for applications that do not work with a newer Python: python3
stays that one (Ubuntu's own tools need it), this one is python3.13. Install the packages of an application into its own
environment (python3.13 -m venv <path>), which has pip.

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

update-packages

add-ppa-repository ppa:deadsnakes/ppa

install-package python3.13 3.13
install-package python3.13-venv 3.13
install-package python3.13-dev 3.13

python3.13 --version
