#!/bin/bash -e

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Installs Docker Engine with the Buildx and Compose plugins from the Docker repository. Conflicting packages of the
distribution (docker.io, docker-compose, podman-docker, containerd, runc) are removed first. The daemon is configured
with: cosyses Docker <version> daemon.sh

OPTIONS:
  --help      Show this message
  --userName  User to add to the docker group (optional)

Example: ${scriptFileName} --userName deploy
EOF
}

if [[ -z "${cosysesPath}" ]]; then
  >&2 echo "No cosyses path exported!"
  echo ""
  exit 1
fi

# Set by the version specific install.sh which sources this script
if [[ -z "${dockerVersion}" ]] || [[ -z "${containerdVersion}" ]] || [[ -z "${buildxVersion}" ]] || [[ -z "${composeVersion}" ]]; then
  >&2 echo "No Docker versions specified!"
  echo ""
  exit 1
fi

userName=
source "${cosysesPath}/prepare-parameters.sh"

# Packages of the distribution that conflict with the ones of the Docker repository
for conflictingPackage in docker.io docker-doc docker-compose docker-compose-v2 podman-docker containerd runc; do
  if dpkg-query -W -f='${Status}' "${conflictingPackage}" 2>/dev/null | grep -q "install ok installed"; then
    echo "Removing conflicting package: ${conflictingPackage}"
    DEBIAN_FRONTEND=noninteractive apt-get remove -y -q "${conflictingPackage}"
  fi
done

# Docker's own instructions add the repository as docker.sources with the key in /etc/apt/keyrings, which apt rejects
# next to docker.list with another key
if [[ -f /etc/apt/sources.list.d/docker.sources ]]; then
  echo "Replacing repository: /etc/apt/sources.list.d/docker.sources"
  rm -f /etc/apt/sources.list.d/docker.sources /etc/apt/keyrings/docker.asc /etc/apt/keyrings/docker.gpg
fi

add-asc-repository "docker.list" "https://download.docker.com/linux/ubuntu" "$(lsb_release -cs)" "stable" "https://download.docker.com/linux/ubuntu/gpg"

install-package containerd.io "${containerdVersion}"
install-package docker-ce-cli "${dockerVersion}"
install-package docker-ce "${dockerVersion}"
install-package docker-buildx-plugin "${buildxVersion}"
install-package docker-compose-plugin "${composeVersion}"

if [[ -n "${userName}" ]]; then
  echo "Adding user: ${userName} to group: docker"
  usermod -a -G docker "${userName}"
fi
