#!/bin/bash -e

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Installs only kubectl, the client, of the Kubernetes version given to cosyses: for development containers and machines
that talk to a cluster but are no node of it. Swap stays as it is.

OPTIONS:
  --help  Show this message

Example: cosyses Kubernetes 1.35 kubectl.sh
EOF
}

if [[ -z "${applicationVersion}" ]]; then
  >&2 echo "No application version exported!"
  echo ""
  exit 1
fi

if [[ -z "${cosysesPath}" ]]; then
  >&2 echo "No cosyses path exported!"
  echo ""
  exit 1
fi

source "${cosysesPath}/prepare-parameters.sh"

add-gpg-repository \
  kubernetes.list \
  "https://pkgs.k8s.io/core:/stable:/v${applicationVersion}/deb/" \
  / \
  / \
  "https://pkgs.k8s.io/core:/stable:/v${applicationVersion}/deb/Release.key"

install-package kubectl
apt-mark hold kubectl

kubectl version --client
