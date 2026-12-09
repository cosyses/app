#!/bin/bash -e

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Sets up a systemd timer (docker-prune.timer) that regularly removes the images no container uses and the build cache,
both only if older than the given age. Images of running and stopped containers are kept, volumes are never touched.
Needs systemd.

OPTIONS:
  --help      Show this message
  --schedule  When to run, as systemd OnCalendar, default: weekly
  --until     Minimum age of removed images and build cache, as Docker duration, default: 168h

Example: ${scriptFileName} --schedule "Sun *-*-* 04:00:00" --until 336h
EOF
}

if [[ -z "${cosysesPath}" ]]; then
  >&2 echo "No cosyses path exported!"
  echo ""
  exit 1
fi

schedule=
until=
source "${cosysesPath}/prepare-parameters.sh"

if [[ -z "${schedule}" ]]; then
  schedule="weekly"
fi

if [[ -z "${until}" ]]; then
  until="168h"
fi

if [[ ! -d /run/systemd/system ]]; then
  >&2 echo "No systemd running, the timer needs it"
  exit 1
fi

if [[ -z "$(command -v docker)" ]]; then
  >&2 echo "Docker is not installed"
  exit 1
fi

dockerBinary=$(command -v docker)

serviceUnit="[Unit]
Description=Remove unused Docker images and build cache older than ${until}
Requires=docker.service
After=docker.service

[Service]
Type=oneshot
ExecStart=${dockerBinary} image prune --all --force --filter until=${until}
ExecStart=${dockerBinary} builder prune --force --filter until=${until}"

timerUnit="[Unit]
Description=Remove unused Docker images and build cache regularly

[Timer]
OnCalendar=${schedule}
RandomizedDelaySec=1h
Persistent=true

[Install]
WantedBy=timers.target"

changed=no
if [[ ! -f /etc/systemd/system/docker-prune.service ]] || [[ "$(cat /etc/systemd/system/docker-prune.service)" != "${serviceUnit}" ]]; then
  echo "Creating service at: /etc/systemd/system/docker-prune.service"
  echo "${serviceUnit}" > /etc/systemd/system/docker-prune.service
  changed=yes
fi
if [[ ! -f /etc/systemd/system/docker-prune.timer ]] || [[ "$(cat /etc/systemd/system/docker-prune.timer)" != "${timerUnit}" ]]; then
  echo "Creating timer at: /etc/systemd/system/docker-prune.timer"
  echo "${timerUnit}" > /etc/systemd/system/docker-prune.timer
  changed=yes
fi

if [[ "${changed}" == "yes" ]]; then
  systemctl daemon-reload
fi

if ! systemctl is-enabled --quiet docker-prune.timer || ! systemctl is-active --quiet docker-prune.timer; then
  echo "Enabling timer: docker-prune.timer"
  systemctl enable --now docker-prune.timer
elif [[ "${changed}" == "yes" ]]; then
  systemctl restart docker-prune.timer
else
  echo "Timer docker-prune.timer is unchanged"
fi
