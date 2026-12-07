#!/bin/bash -e

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Installs Python 3.14, the Python of Ubuntu 26.04, from the Ubuntu packages with venv and pip. Ubuntu marks this Python
as externally managed (PEP 668): install the packages of an application into its own environment
(python3 -m venv <path>), not with pip into the system.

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

install-package python3 3.14
install-package python3-venv 3.14
install-package python3-pip

python3 --version
