#!/bin/bash -e

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Runs a command of an application in any language as a service, e.g. a web application with its own HTTP server. Writes
the start script /usr/local/bin/<name>-start. In containers of the cosyses images it writes the start and stop scripts
in /usr/local/lib/start and /usr/local/lib/stop, so the service starts with the container and its output appears in the
container log, otherwise a systemd service. The command runs in its own process group, which is stopped as a whole. Run
it again with other options to change the configuration.

The environment of the container is passed to the command, with HOME set to a home the user can write to and
LANG to C.UTF-8 if it is not set. The environment file can add variables to it.

OPTIONS:
  --help             Show this message
  --name             Name of the service, e.g. api
  --path             Path to run the command in
  --command          Command to run in the path
  --user             User running the command, default: www-data
  --environmentFile  File with variables (NAME=value per line) to export before the command, default: none
  --profileFile      Script to source before the command, e.g. /etc/profile.d/dotnet.sh, default: none
  --home             Home of the command, default: the home of the user if it is writable, otherwise
                     /var/lib/cosyses-home/<user>
  --description      Description of the systemd service, default: the name
  --writtenBy        Routine named in the start script, default: cosyses Cosyses service.sh
  --start            Start (or restart) the service now (yes/no), default: no

Example: ${scriptFileName} --name api --path /var/www/api --command "./api --port 8080" --start yes
EOF
}

name=
path=
command=
user=
environmentFile=
profileFile=
home=
description=
writtenBy=
start=

if [[ -z "${cosysesPath}" ]]; then
  >&2 echo "No cosyses path exported!"
  echo ""
  exit 1
fi

source "${cosysesPath}/prepare-parameters.sh"

if [[ -z "${name}" ]]; then
  >&2 echo "No service name specified!"
  usage
  exit 1
fi

if [[ ! "${name}" =~ ^[a-zA-Z0-9_-]+$ ]]; then
  >&2 echo "Invalid service name: ${name}, use letters, digits, - and _"
  exit 1
fi

if [[ -z "${path}" ]]; then
  >&2 echo "No path specified!"
  usage
  exit 1
fi

if [[ ! -d "${path}" ]]; then
  >&2 echo "Path not found: ${path}"
  exit 1
fi

if [[ -z "${command}" ]]; then
  >&2 echo "No command specified!"
  usage
  exit 1
fi

if [[ -z "${user}" ]]; then
  user="www-data"
fi

if ! id "${user}" >/dev/null 2>&1; then
  >&2 echo "User not found: ${user}"
  exit 1
fi

if [[ -n "${environmentFile}" ]] && [[ ! -f "${environmentFile}" ]]; then
  >&2 echo "Environment file not found: ${environmentFile}"
  exit 1
fi

if [[ -n "${profileFile}" ]] && [[ ! -f "${profileFile}" ]]; then
  >&2 echo "Profile file not found: ${profileFile}"
  exit 1
fi

if [[ -z "${home}" ]]; then
  source "${cosysesPath}/Cosyses/user-home.sh"
  home="${userHome}"
fi

if [[ -z "${description}" ]]; then
  description="${name}"
fi

if [[ -z "${writtenBy}" ]]; then
  writtenBy="cosyses Cosyses service.sh"
fi

if [[ -z "${start}" ]]; then
  start="no"
fi

startScript="/usr/local/bin/${name}-start"
echo "Creating start script at: ${startScript}"
cat <<EOF > "${startScript}"
#!/usr/bin/env bash
# Written by: ${writtenBy}
cd $(printf '%q' "${path}") || exit 1
export HOME=$(printf '%q' "${home}")
export LANG="\${LANG:-C.UTF-8}"
EOF
if [[ -n "${profileFile}" ]]; then
  cat <<EOF >> "${startScript}"
source $(printf '%q' "${profileFile}")
EOF
fi
if [[ -n "${environmentFile}" ]]; then
  cat <<EOF >> "${startScript}"
set -a
source $(printf '%q' "${environmentFile}")
set +a
EOF
fi
# runuser sets HOME to the home of the user in /etc/passwd, so it is set again behind it
cat <<EOF >> "${startScript}"
if [[ "\$(id -u)" == "0" ]] && [[ $(printf '%q' "${user}") != "root" ]]; then
  exec runuser -u $(printf '%q' "${user}") -- env HOME="\${HOME}" bash -c $(printf '%q' "${command}")
fi
exec bash -c $(printf '%q' "${command}")
EOF
chmod 0755 "${startScript}"

if [[ -f /.dockerenv ]]; then
  pidFile="/var/run/${name}.pid"

  mkdir -p /usr/local/lib/start /usr/local/lib/stop

  echo "Creating start script at: /usr/local/lib/start/50-${name}.sh"
  cat <<EOF > "/usr/local/lib/start/50-${name}.sh"
#!/usr/bin/env bash
echo "Starting ${name}"
touch /usr/local/lib/start/container.out
setsid nohup ${startScript} >> /usr/local/lib/start/container.out 2>&1 < /dev/null &
echo "\$!" > ${pidFile}
EOF
  chmod +x "/usr/local/lib/start/50-${name}.sh"

  echo "Creating stop script at: /usr/local/lib/stop/50-${name}.sh"
  cat <<EOF > "/usr/local/lib/stop/50-${name}.sh"
#!/usr/bin/env bash
echo "Stopping ${name}"
if [[ -f ${pidFile} ]]; then
  pid=\$(cat ${pidFile})
  kill -15 -- "-\${pid}" 2>/dev/null || true
  for i in {1..30}; do
    kill -0 -- "-\${pid}" 2>/dev/null || break
    sleep 1
  done
  kill -9 -- "-\${pid}" 2>/dev/null || true
  rm -f ${pidFile}
fi
EOF
  chmod +x "/usr/local/lib/stop/50-${name}.sh"

  if [[ "${start}" == "yes" ]]; then
    "/usr/local/lib/stop/50-${name}.sh"
    "/usr/local/lib/start/50-${name}.sh"
  fi
else
  echo "Creating systemd service at: /etc/systemd/system/${name}.service"
  cat <<EOF > "/etc/systemd/system/${name}.service"
[Unit]
Description=${description}
After=network.target

[Service]
Type=simple
ExecStart=${startScript}
Restart=on-failure

[Install]
WantedBy=multi-user.target
EOF
  systemctl daemon-reload
  systemctl enable "${name}"

  if [[ "${start}" == "yes" ]]; then
    systemctl restart "${name}"
  fi
fi
