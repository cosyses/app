#!/bin/bash -e

# Creates and runs an application of a small web framework for Python. Sourced by the version specific install.sh of a
# framework (e.g. Starlette/1.11/Ubuntu/install.sh), which sets before:
#   serverTitle               name of the framework, e.g. Starlette
#   serverPythonVersion       oldest version of Python it runs with
#   serverPackages            array with the lines for requirements.txt
#   serverPath                directory with the files for new projects (project) and the demo application (demo)
#   serverModule              default module and name of the application, e.g. main:app
#   serverProductionCommand   command of the production server in .venv/bin, with MODULE and PORT for these values
#   serverDevelopmentCommand  the same for the server that reloads changed files
#   serverRunner              the production server, for the help
#   frameworkName             default name of the service, the database and its user, e.g. starlette
#   frameworkPort             default HTTP port
# and optionally:
#   serverDemoPackages        array with further lines for the demo application
#   serverDemoTestPackage     line with the package the tests of the demo need, if an older version needs another one
#   serverModuleNote          what an existing project needs, for the help

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Creates a project with ${serverTitle} in a directory, or takes over the project the directory already has (with a
requirements.txt). Installs its packages into the environment .venv of the project, writes its settings to .env and runs
it as a service with ${serverRunner}. Python has to be installed (cosyses Python ${frameworkPythonVersion:-3.14}).

The variables in .env are exported to the application (the file is read by bash), with a database host DATABASE_URL
(postgresql://user:password@host:port/name).

OPTIONS:
  --help              Show this message
  --appPath           Directory of the project
  --user              System user who owns the project and runs it, default: the owner of the directory, www-data if it
                      is root or the directory does not exist
  --module            Module and name of the application, default: ${serverModule}${serverModuleNote:+
                      ${serverModuleNote}}
  --mode              production or development (reloads changed files), default: production
  --hostName          Host name of the application, not used by ${serverTitle}
  --port              HTTP port, default: ${frameworkPort}
  --databaseHost      PostgreSQL host, default: none
  --databasePort      PostgreSQL port, default: 5432
  --databaseName      Database name, default: ${frameworkName}
  --databaseUser      Database user, default: ${frameworkName}
  --databasePassword  Database password
  --demo              Create a new project with a demo start page and a form, which keeps its entries in the database, or
                      in SQLite (app.db) without one (yes/no), default: no
  --serviceName       Name of the service, default: ${frameworkName}, "-" for no service
  --start             Start (or restart) the service now (yes/no), default: yes

Example: ${scriptFileName} --appPath /var/www/${frameworkName} --port ${frameworkPort}
EOF
}

if [[ -z "${cosysesPath}" ]]; then
  >&2 echo "No cosyses path exported!"
  echo ""
  exit 1
fi

for serverSetting in serverTitle serverPythonVersion serverPackages serverPath serverModule serverProductionCommand serverDevelopmentCommand serverRunner frameworkName frameworkPort; do
  if [[ -z "${!serverSetting}" ]]; then
    >&2 echo "No ${serverSetting} specified!"
    echo ""
    exit 1
  fi
done

appPath=
user=
module=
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

source "${cosysesPath}/Cosyses/framework.sh"

if [[ -z "${module}" ]]; then
  module="${serverModule}"
fi

newestPython "${serverPythonVersion}" > /dev/null

packages=( "${serverPackages[@]}" )
createCommand="mkdir project && cp $(printf '%q' "${cosysesPath}/Python/project/.gitignore") project/"
if [[ "${demo}" == "yes" ]]; then
  createCommand+=" && cp -r $(printf '%q' "${cosysesPath}/Python/demo")/. $(printf '%q' "${serverPath}/demo")/. project/"
  if [[ -n "${serverDemoTestPackage}" ]]; then
    createCommand+=" && printf '%s\n' '-r requirements.txt' $(printf '%q' "${serverDemoTestPackage}") > project/requirements-dev.txt"
  fi
  packages+=( "${serverDemoPackages[@]}" )
else
  createCommand+=" && cp -r $(printf '%q' "${serverPath}/project")/. project/"
fi
createCommand+=" && printf '%s\n'$(printf ' %q' "${packages[@]}") >> project/requirements.txt"

cosyses \
  --applicationName Cosyses \
  --applicationScript create-project.sh \
  --appPath "${appPath}" \
  --projectFile requirements.txt \
  --createCommand "${createCommand}" \
  --installCommand "$(pythonInstallCommand)" \
  --user "${user}"

createEnvFile
if [[ -n "${databaseHost}" ]]; then
  setEnvValue DATABASE_URL "$(databaseUrl)"
fi

waitForDatabase

if [[ "${demo}" == "yes" ]] && [[ -f "${appPath}/database.py" ]]; then
  echo "Creating tables of the demo"
  runWithEnv ".venv/bin/python database.py"
fi

if [[ "${mode}" == "production" ]]; then
  serverCommand="${serverProductionCommand}"
else
  serverCommand="${serverDevelopmentCommand}"
fi
serverCommand="${serverCommand//PORT/"${port}"}"
serverCommand="${serverCommand//MODULE/"$(printf '%q' "${module}")"}"

createService "exec .venv/bin/${serverCommand}" \
  --environmentFile "${envFile}" \
  --description "${serviceName} (${serverTitle})" \
  --writtenBy "cosyses ${serverTitle}"
