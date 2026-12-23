#!/bin/bash -e

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Runs a .NET application (SDK installed with: cosyses DotNet <version>) as a service, e.g. the development server of an
ASP.NET Core project with "dotnet watch run" or a .NET Aspire AppHost with "dotnet run". Writes the start script
/usr/local/bin/<name>-start. In containers of the cosyses images it writes the start and stop scripts in
/usr/local/lib/start and /usr/local/lib/stop, so the service starts with the container and its output appears in the
container log, otherwise a systemd service. The command runs in its own process group, which is stopped as a whole. Run
it again with other options to change the configuration.

The environment of the container is passed to the command, with HOME set to the home of the user (NuGet keeps its
packages there) and the variables of /etc/profile.d/dotnet.sh. The environment file can add variables to it.

OPTIONS:
  --help             Show this message
  --name             Name of the service, e.g. api
  --path             Path of the project or solution to run the command in
  --command          Command to run in the path, default: dotnet watch run --non-interactive
  --user             User running the command, default: the owner of the path, www-data if it is root
  --environmentFile  File with variables (NAME=value per line) to export before the command, default: none
  --restore          Restore the packages (and the local tools of a tool manifest) with the user now (yes/no),
                     default: no
  --start            Start (or restart) the service now (yes/no), default: no

Example: ${scriptFileName} --name api --path /var/www/app/src/Api --restore yes --start yes
EOF
}

name=
path=
command=
user=
environmentFile=
restore=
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

if [[ ! -d "${path}" ]]; then
  >&2 echo "Path not found: ${path}"
  exit 1
fi

if [[ -z "${command}" ]]; then
  command="dotnet watch run --non-interactive"
fi

if [[ -z "${user}" ]]; then
  user=$(stat -L -c '%U' "${path}")
  if [[ "${user}" == "root" ]] || [[ "${user}" == "UNKNOWN" ]]; then
    user="www-data"
  fi
fi

if ! id "${user}" >/dev/null 2>&1; then
  >&2 echo "User not found: ${user}"
  exit 1
fi

if [[ -z "${restore}" ]]; then
  restore="no"
fi

if [[ -z "${start}" ]]; then
  start="no"
fi

if ! command -v dotnet >/dev/null; then
  >&2 echo ".NET not found, install it first with: cosyses DotNet <version>"
  exit 1
fi

# NuGet, the first run of the SDK and dotnet watch need a writable home
userHomeBase="/var/lib/dotnet-home"
source "${cosysesPath}/Cosyses/user-home.sh"

if [[ "${restore}" == "yes" ]]; then
  echo "Restoring packages in: ${path}"
  restoreCommand="if [[ -f .config/dotnet-tools.json ]]; then dotnet tool restore; fi; dotnet restore"
  # Several services may use the same path, the lock lets only one of them restore
  runuser -u "${user}" -- env HOME="${userHome}" flock "${path}" bash -c "source /etc/profile.d/dotnet.sh && cd $(printf '%q' "${path}") && ${restoreCommand}"
fi

serviceArguments=( --name "${name}" --path "${path}" --command "${command}" --user "${user}" --home "${userHome}" --start "${start}" )
if [[ -n "${environmentFile}" ]]; then
  serviceArguments+=( --environmentFile "${environmentFile}" )
fi

cosyses \
  --applicationName Cosyses \
  --applicationScript service.sh \
  --profileFile /etc/profile.d/dotnet.sh \
  --description "${name} (.NET)" \
  --writtenBy "cosyses DotNet service.sh" \
  "${serviceArguments[@]}"
