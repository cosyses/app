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

The environment of the container is passed to the command, with HOME set to a home the user can write to (npm keeps its
cache there). The environment file can add variables to it.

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

source "${cosysesPath}/Cosyses/user-home.sh"

if [[ "${npmInstall}" == "yes" ]]; then
  # Several services may use the same path, the lock lets only one of them install
  if [[ -f "${path}/package-lock.json" ]]; then
    npmCommand="npm ci"
  else
    npmCommand="npm install"
  fi
  echo "Installing packages with ${npmCommand} in: ${path}"
  runuser -u "${user}" -- env HOME="${userHome}" flock "${path}" bash -c "cd $(printf '%q' "${path}") && if [[ -d node_modules ]]; then echo 'Packages already installed'; else ${npmCommand}; fi"
fi

serviceArguments=( --name "${name}" --path "${path}" --command "${command}" --user "${user}" --home "${userHome}" --start "${start}" )
if [[ -n "${environmentFile}" ]]; then
  serviceArguments+=( --environmentFile "${environmentFile}" )
fi

cosyses \
  --applicationName Cosyses \
  --applicationScript service.sh \
  --description "${name} (Node.js)" \
  --writtenBy "cosyses Node.js service.sh" \
  "${serviceArguments[@]}"
