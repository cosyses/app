#!/bin/bash -e

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Installs kubelet, kubeadm and kubectl 1.35 for a node of a cluster, holds them at that version and turns swap off
(not in a container, where swap belongs to the host). Only the client: cosyses Kubernetes 1.35 kubectl.sh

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

add-gpg-repository \
  kubernetes.list \
  https://pkgs.k8s.io/core:/stable:/v1.35/deb/ \
  / \
  / \
  https://pkgs.k8s.io/core:/stable:/v1.35/deb/Release.key

install-package kubelet
install-package kubeadm
install-package kubectl

apt-mark hold kubelet
apt-mark hold kubeadm
apt-mark hold kubectl

if [[ -f /.dockerenv ]]; then
  echo "Leaving swap as it is in a container"
else
  swapoff -a
  sed -i '/ swap / s/^\(.*\)$/#\1/g' /etc/fstab
fi
