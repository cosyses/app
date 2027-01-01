#!/bin/bash -e

# Creates and runs a web application written in Go. Sourced by the version specific install.sh of a framework (e.g.
# Echo/5.5/Ubuntu/install.sh), which sets before:
#   goFramework           name of the framework and its directory, e.g. Echo
#   goFrameworkModule     module of the framework, e.g. github.com/labstack/echo/v5
#   goFrameworkVersion    version of the module (major.minor), e.g. 5.5
#   goFrameworkGoVersion  oldest Go version a new project runs with, e.g. 1.25
#   goVariables           variables written to .env, only for the usage text, e.g. PORT
#   goModeVariable        variable with the mode of the framework, empty if it has none, e.g. GIN_MODE
#   goModeProduction      its value in production mode
#   goModeDevelopment     its value in development mode
#   goDemoFiles           array, files of Go/web/demo-handlers the demo also gets: handlers.go (page and form for net/http),
#                         api_test.go (test of an API at /api/notes)
#   goModules             array, other modules a new project needs in a certain version, e.g. google.golang.org/grpc@v1
#   goTool                package of a tool a new project gets, e.g. goa.design/goa/v3/cmd/goa, with the version of the
#                         framework
#   goGenerate            yes: a new project generates code (go generate) before its modules are completed
#   goProjectSuffix       suffix of the directories project and demo, if an older version needs other files, e.g. -4
#   goDemoChanges         directory with single files of the demo that are different in an older version, e.g. demo-1.7
#   frameworkName         default name of the service, the database and its user, e.g. echo
#   frameworkOutdated     see Cosyses/framework.sh
# The directory of the framework has the main.go of a new project in project/ and the files of the demo application in
# demo/, which are added to those in Go/web/demo.

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Creates a Go project with the web framework ${goFramework} in a directory, or takes over the project the directory
already has. Downloads its modules, writes its settings to .env, builds it and runs it as a service. Go has to be
installed (cosyses Go 1.27).

The variables in .env are exported to the application (the file is read by bash): ${goVariables} and with a database
host DATABASE_URL (postgresql://user:password@host:port/name).

OPTIONS:
  --help              Show this message
  --appPath           Directory of the project
  --user              System user who owns the project and runs it, default: the owner of the directory, www-data if it
                      is root or the directory does not exist
  --mode              production (builds bin/app and runs it) or development (rebuilds and restarts after changes with
                      Air, if the project has it as a tool), default: production
  --hostName          Host name of the application, not used by ${goFramework}
  --port              HTTP port, default: 8080
  --databaseHost      PostgreSQL host, default: none
  --databasePort      PostgreSQL port, default: 5432
  --databaseName      Database name, default: ${frameworkName}
  --databaseUser      Database user, default: ${frameworkName}
  --databasePassword  Database password
  --demo              Create a new project with a demo start page and a form, which keeps its entries in the database, or
                      in memory without one (yes/no), default: no
  --serviceName       Name of the service, default: ${frameworkName}, "-" for no service
  --start             Start (or restart) the service now (yes/no), default: yes

Example: ${scriptFileName} --appPath /var/www/${frameworkName} --port 8080
EOF
}

if [[ -z "${cosysesPath}" ]]; then
  >&2 echo "No cosyses path exported!"
  echo ""
  exit 1
fi

if [[ -z "${goFramework}" ]] || [[ -z "${goFrameworkModule}" ]] || [[ -z "${goFrameworkVersion}" ]] || [[ -z "${goFrameworkGoVersion}" ]]; then
  >&2 echo "No framework, module, version and Go version specified!"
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

frameworkPort="8080"
source "${cosysesPath}/Cosyses/framework.sh"

goVersion=$(go env GOVERSION 2>/dev/null || true)
if [[ -z "${goVersion}" ]] || [[ "$(printf '%s\n' "${goFrameworkGoVersion}" "${goVersion#go}" | sort -V | head -n 1)" != "${goFrameworkGoVersion}" ]]; then
  >&2 echo "${goFramework} ${goFrameworkVersion} needs Go ${goFrameworkGoVersion} or newer, install it first (e.g. cosyses Go 1.27)"
  exit 1
fi

createCommand="mkdir project && cp $(printf '%q' "${cosysesPath}/Go/web/project/.gitignore") project/"
if [[ "${demo}" == "yes" ]]; then
  for goDemoFile in "${goDemoFiles[@]}"; do
    createCommand+=" && cp $(printf '%q' "${cosysesPath}/Go/web/demo-handlers/${goDemoFile}") project/"
  done
  createCommand+=" && cp -r $(printf '%q' "${cosysesPath}/Go/web/demo")/. $(printf '%q' "${cosysesPath}/${goFramework}/demo${goProjectSuffix}")/. project/"
  if [[ -n "${goDemoChanges}" ]]; then
    createCommand+=" && cp -r $(printf '%q' "${cosysesPath}/${goFramework}/${goDemoChanges}")/. project/"
  fi
else
  createCommand+=" && cp -r $(printf '%q' "${cosysesPath}/${goFramework}/project${goProjectSuffix}")/. project/"
fi
createCommand+=" && cd project && go mod init app"
createCommand+=" && go get ${goFrameworkModule}@v${goFrameworkVersion}"
createCommand+=" && go get -tool github.com/air-verse/air@v1"
for goModule in "${goModules[@]}"; do
  createCommand+=" && go get ${goModule}"
done
if [[ -n "${goTool}" ]]; then
  createCommand+=" && go get -tool ${goTool}@v${goFrameworkVersion}"
fi
if [[ "${goGenerate}" == "yes" ]]; then
  createCommand+=" && go generate ."
fi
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
if [[ -n "${goModeVariable}" ]]; then
  if [[ "${mode}" == "production" ]]; then
    setEnvValue "${goModeVariable}" "${goModeProduction}"
  else
    setEnvValue "${goModeVariable}" "${goModeDevelopment}"
  fi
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
  --description "${serviceName} (${goFramework})" \
  --writtenBy "cosyses ${goFramework}"
