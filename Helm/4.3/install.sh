#!/bin/bash -e

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Installs Helm 4.3, the package manager for Kubernetes (the official release binary, checksum-verified), to
/usr/local/bin/helm.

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

helmVersion="4.3.3"
helmChecksumAmd64="6cdf79e68da335e67f615c89c9ff090ff4733dbfef5ee8fd5f93ffbdd7460656"
helmChecksumArm64="4df87b2eb63600185b960efb3eb16524e4cc50a0165555943639fae4ca462637"

source "${cosysesPath}/Helm/install-base.sh"
