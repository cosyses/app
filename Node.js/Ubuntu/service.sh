#!/bin/bash -e

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Runs a Node.js application (installed with: cosyses Node.js <version>) as a service, e.g. the development server of
Next.js or Nuxt with "npm run dev". Writes the start script /usr/local/bin/<name>-start. In containers of the cosyses
images it writes the start and stop scripts in /usr/local/lib/start and /usr/local/lib/stop, so the service starts with
the container and its output appears in the container log, otherwise a systemd service. The command runs in its own
process group, which is stopped as a whole. Run it again with other options to change the configuration.

The environment of the container is passed to the command, the environment file can add variables to it.

OPTIONS:
  --help             Show this message
  --name             Name of the service, e.g. nextjs
  --path             Path of the application (with package.json)
  --command          Command to run in the path, default: npm start
  --user             User running the command, default: www-data
  --environmentFile  File with variables (NAME=value per line) to export before the command, default: none
  --npmInstall       Install the packages with npm ci (npm install without package-lock.json) when node_modules is
                     missing (yes/no), default: no
  --start            Start (or restart) the service now (yes/no), default: no

Example: ${scriptFileName} --name nextjs --path /var/www/frontend --command "npm run dev" --npmInstall yes
EOF
}

name=
path=
command=
user=
environmentFile=
npmInstall=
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

if [[ ! -f "${path}/package.json" ]]; then
  >&2 echo "No package.json found in: ${path}"
  exit 1
fi

if [[ -z "${command}" ]]; then
  command="npm start"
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

if [[ -z "${npmInstall}" ]]; then
  npmInstall="no"
fi

if [[ -z "${start}" ]]; then
  start="no"
fi

if ! command -v node >/dev/null || ! command -v npm >/dev/null; then
  >&2 echo "Node.js not found, install it first with: cosyses Node.js <version>"
  exit 1
fi

if [[ "${npmInstall}" == "yes" ]]; then
  # Several services may use the same path, the lock lets only one of them install
  if [[ -f "${path}/package-lock.json" ]]; then
    npmCommand="npm ci"
  else
    npmCommand="npm install"
  fi
  echo "Installing packages with ${npmCommand} in: ${path}"
  runuser -u "${user}" -- flock "${path}" bash -c "cd $(printf '%q' "${path}") && if [[ -d node_modules ]]; then echo 'Packages already installed'; else ${npmCommand}; fi"
fi

startScript="/usr/local/bin/${name}-start"
echo "Creating start script at: ${startScript}"
cat <<EOF > "${startScript}"
#!/usr/bin/env bash
# Written by: cosyses Node.js service.sh
cd $(printf '%q' "${path}") || exit 1
EOF
if [[ -n "${environmentFile}" ]]; then
  cat <<EOF >> "${startScript}"
set -a
source $(printf '%q' "${environmentFile}")
set +a
EOF
fi
cat <<EOF >> "${startScript}"
if [[ "\$(id -u)" == "0" ]] && [[ $(printf '%q' "${user}") != "root" ]]; then
  exec runuser -u $(printf '%q' "${user}") -- bash -c $(printf '%q' "${command}")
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
Description=${name} (Node.js)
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
