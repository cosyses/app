#!/bin/bash -e

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Writes the configuration of the Docker daemon (/etc/docker/daemon.json) and restarts the daemon if it changed and
runs under systemd. With --liveRestore yes, running containers keep running during the restart.

OPTIONS:
  --help             Show this message
  --logMaxSize       Maximum size of a container log file before it is rotated, default: 10m
  --logMaxFile       Number of rotated log files to keep per container, default: 3
  --noNewPrivileges  Containers can't gain new privileges, e.g. through setuid binaries (yes/no), default: no
  --icc              Containers on the default bridge network can talk to each other (yes/no), default: yes
  --liveRestore      Containers keep running while the daemon restarts or updates (yes/no), default: no
  --userlandProxy    Published ports go through the userland proxy instead of iptables only (yes/no), default: yes

Example: ${scriptFileName} --noNewPrivileges yes --icc no --liveRestore yes --userlandProxy no
EOF
}

if [[ -z "${cosysesPath}" ]]; then
  >&2 echo "No cosyses path exported!"
  echo ""
  exit 1
fi

logMaxSize=
logMaxFile=
noNewPrivileges=
icc=
liveRestore=
userlandProxy=
source "${cosysesPath}/prepare-parameters.sh"

if [[ -z "${logMaxSize}" ]]; then
  logMaxSize="10m"
fi

if [[ -z "${logMaxFile}" ]]; then
  logMaxFile="3"
fi

if [[ -z "${noNewPrivileges}" ]]; then
  noNewPrivileges="no"
fi

if [[ -z "${icc}" ]]; then
  icc="yes"
fi

if [[ -z "${liveRestore}" ]]; then
  liveRestore="no"
fi

if [[ -z "${userlandProxy}" ]]; then
  userlandProxy="yes"
fi

toBoolean()
{
  if [[ "${2}" == "yes" ]]; then
    echo "true"
  elif [[ "${2}" == "no" ]]; then
    echo "false"
  else
    >&2 echo "Invalid value for ${1}: ${2}, use yes or no"
    exit 1
  fi
}

noNewPrivilegesValue=$(toBoolean noNewPrivileges "${noNewPrivileges}")
iccValue=$(toBoolean icc "${icc}")
liveRestoreValue=$(toBoolean liveRestore "${liveRestore}")
userlandProxyValue=$(toBoolean userlandProxy "${userlandProxy}")

install-package jq

daemonConfiguration=$(jq -n \
  --arg logMaxSize "${logMaxSize}" \
  --arg logMaxFile "${logMaxFile}" \
  --argjson noNewPrivileges "${noNewPrivilegesValue}" \
  --argjson icc "${iccValue}" \
  --argjson liveRestore "${liveRestoreValue}" \
  --argjson userlandProxy "${userlandProxyValue}" \
  '{
    "log-driver": "json-file",
    "log-opts": {"max-size": $logMaxSize, "max-file": $logMaxFile},
    "no-new-privileges": $noNewPrivileges,
    "icc": $icc,
    "live-restore": $liveRestore,
    "userland-proxy": $userlandProxy
  }')

mkdir -p /etc/docker
if [[ -f /etc/docker/daemon.json ]] && [[ "$(cat /etc/docker/daemon.json)" == "${daemonConfiguration}" ]]; then
  echo "Configuration at /etc/docker/daemon.json is unchanged"
  exit 0
fi

echo "Creating configuration at: /etc/docker/daemon.json"
echo "${daemonConfiguration}" > /etc/docker/daemon.json

if [[ -d /run/systemd/system ]] && systemctl is-active --quiet docker; then
  echo "Restarting Docker"
  systemctl restart docker
fi
