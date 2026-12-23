#!/bin/bash -e

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Creates a Go project with the web framework Gin in a directory, or takes over the project the directory already has.
Downloads its modules, writes its settings to .env, builds it and runs it as a service. Go has to be installed (cosyses
Go 1.27).

The variables in .env are exported to the application (the file is read by bash): PORT, GIN_MODE and with a database
host DATABASE_URL (postgresql://user:password@host:port/name).

OPTIONS:
  --help              Show this message
  --appPath           Directory of the project
  --user              System user who owns the project and runs it, default: the owner of the directory, www-data if it
                      is root or the directory does not exist
  --mode              production (builds bin/app and runs it) or development (debug mode, rebuilds and restarts after
                      changes with Air, if the project has it as a tool), default: production
  --hostName          Host name of the application, not used by Gin
  --port              HTTP port, default: 8080
  --databaseHost      PostgreSQL host, default: none
  --databasePort      PostgreSQL port, default: 5432
  --databaseName      Database name, default: gin
  --databaseUser      Database user, default: gin
  --databasePassword  Database password
  --demo              Create a new project with a demo start page and a form, which keeps its entries in the database, or
                      in memory without one (yes/no), default: no
  --serviceName       Name of the service, default: gin, "-" for no service
  --start             Start (or restart) the service now (yes/no), default: yes

Example: ${scriptFileName} --appPath /var/www/gin --port 8080
EOF
}

if [[ -z "${cosysesPath}" ]]; then
  >&2 echo "No cosyses path exported!"
  echo ""
  exit 1
fi

# Set by the version specific install.sh which sources this script
if [[ -z "${ginVersion}" ]] || [[ -z "${ginGoVersion}" ]]; then
  >&2 echo "No Gin and Go version specified!"
  echo ""
  exit 1
fi

appPath=
user=
mode=
hostName=
port=
databaseHost=
databasePort=
databaseName=
databaseUser=
databasePassword=
demo=
serviceName=
start=
source "${cosysesPath}/prepare-parameters.sh"

frameworkName="gin"
frameworkPort="8080"
source "${cosysesPath}/Cosyses/framework.sh"

goVersion=$(go env GOVERSION 2>/dev/null || true)
if [[ -z "${goVersion}" ]] || [[ "$(printf '%s\n' "${ginGoVersion}" "${goVersion#go}" | sort -V | head -n 1)" != "${ginGoVersion}" ]]; then
  >&2 echo "Gin ${ginVersion} needs Go ${ginGoVersion} or newer, install it first (e.g. cosyses Go 1.27)"
  exit 1
fi

createCommand="cp -r $(printf '%q' "${cosysesPath}/Gin/project") project"
if [[ "${demo}" == "yes" ]]; then
  createCommand+=" && cp -r $(printf '%q' "${cosysesPath}/Gin/demo")/. project/"
fi
createCommand+=" && cd project && go mod init app"
createCommand+=" && go get github.com/gin-gonic/gin@v${ginVersion}"
createCommand+=" && go get -tool github.com/air-verse/air@v1"
createCommand+=" && go mod tidy"

cosyses \
  --applicationName Cosyses \
  --applicationScript create-project.sh \
  --appPath "${appPath}" \
  --projectFile go.mod \
  --createCommand "${createCommand}" \
  --user "${user}"

createEnvFile
setEnvValue PORT "${port}"
if [[ "${mode}" == "production" ]]; then
  setEnvValue GIN_MODE release
else
  setEnvValue GIN_MODE debug
fi
if [[ -n "${databaseHost}" ]]; then
  setEnvValue DATABASE_URL "$(databaseUrl)"
fi

waitForDatabase

if [[ "${mode}" == "production" ]]; then
  echo "Building project"
  runInApp go build -o bin/app .
  serviceCommand="exec bin/app"
elif runInApp go tool -n air > /dev/null; then
  serviceCommand="exec go tool air"
else
  serviceCommand="exec go run ."
fi

createService "${serviceCommand}" \
  --environmentFile "${envFile}" \
  --description "${serviceName} (Gin)" \
  --writtenBy "cosyses Gin"
