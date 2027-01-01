#!/bin/bash -e

# Creates and runs a data application written in Python. Sourced by the version specific install.sh of a framework (e.g.
# Streamlit/1.69/Ubuntu/install.sh), which sets before:
#   dataFramework         name of the framework and its directory, e.g. Streamlit
#   dataPackage           package of the framework, e.g. streamlit
#   dataVersion           version of the package (major.minor), e.g. 1.69
#   dataPythonVersion     oldest Python version it runs with, e.g. 3.11
#   dataRequirements      further packages of a new project, separated by \n, empty for none
#   dataProductionServer  server of the production mode, only for the usage text
#   dataPort              default HTTP port
#   frameworkName         default name of the service, the database and its user, e.g. streamlit
# and defines the functions productionCommand and developmentCommand, which print the command of the service and can use
# the options (port, hostName). Optionally:
#   dataAppFile           file with the application, default: app.py
#   dataRuntime           what else has to be installed, for the usage text
#   dataOrigin            yes: has the option --origin
#   dataOptions           usage text of further options, which the functions can use
#   dataProjectSuffix     suffix of the directory project, if an older version needs other files, e.g. -0.6
#   dataDemoSuffix        the same for the directory demo
#   checkRuntime          function that fails if something is missing
#   writeSettings         function that writes further settings with setEnvValue, can use the options and origin
# The directory of the framework has the app.py of a new project in project/ and the files of the demo application in
# demo/, which are added to the database.py and requirements.txt in Python/demo.

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Creates a ${dataFramework} project in a directory, or takes over the project the directory already has (with a
requirements.txt and the application in ${dataAppFile:-app.py}). Installs its packages into the environment .venv of the
project, writes its settings to .env and runs it as a service. Python has to be installed (cosyses Python ${frameworkPythonVersion:-3.14})${dataRuntime:+,
also ${dataRuntime}}.

The variables in .env are exported to the application (the file is read by bash), with a database host DATABASE_URL
(postgresql://user:password@host:port/name).

OPTIONS:
  --help              Show this message
  --appPath           Directory of the project
  --user              System user who owns the project and runs it, default: the owner of the directory, www-data if it
                      is root or the directory does not exist
  --mode              production (${dataProductionServer}) or development (shows changes of the files), default:
                      production
  --hostName          Host name of the application, default: localhost
  --port              HTTP port, default: ${dataPort}${dataOrigin:+
  --origin            Address of the application in the browser. Needed if a server in front of the application offers it
                      with HTTPS or another port, e.g. https://www.example.com, default: http:// and the host name (with
                      the port for localhost)}${dataOptions:+
${dataOptions}}
  --databaseHost      PostgreSQL host, default: none
  --databasePort      PostgreSQL port, default: 5432
  --databaseName      Database name, default: ${frameworkName}
  --databaseUser      Database user, default: ${frameworkName}
  --databasePassword  Database password
  --demo              Create a new project with a demo page and a form, which keeps its entries in the database, or in
                      SQLite (app.db) without one (yes/no), default: no
  --serviceName       Name of the service, default: ${frameworkName}, "-" for no service
  --start             Start (or restart) the service now (yes/no), default: yes

Example: ${scriptFileName} --appPath /var/www/${frameworkName} --hostName www.example.com
EOF
}

if [[ -z "${cosysesPath}" ]]; then
  >&2 echo "No cosyses path exported!"
  echo ""
  exit 1
fi

if [[ -z "${dataFramework}" ]] || [[ -z "${dataPackage}" ]] || [[ -z "${dataVersion}" ]] || [[ -z "${dataPythonVersion}" ]] || [[ -z "${dataPort}" ]]; then
  >&2 echo "No framework, package, version, Python version and port specified!"
  echo ""
  exit 1
fi

appPath=
user=
mode=
hostName=
port=
origin=
databaseHost=
databasePort=
databaseName=
databaseUser=
databasePassword=
demo=
serviceName=
start=
source "${cosysesPath}/prepare-parameters.sh"

frameworkPort="${dataPort}"
source "${cosysesPath}/Cosyses/framework.sh"

# Checks only, create-project.sh uses the newest Python as well
newestPython "${dataPythonVersion}" > /dev/null
if declare -F checkRuntime > /dev/null; then
  checkRuntime
fi

if [[ -z "${origin}" ]]; then
  origin="http://${hostName%%,*}"
  if [[ "${origin}" == "http://localhost" ]]; then
    origin+=":${port}"
  fi
fi

createCommand="mkdir project && cp $(printf '%q' "${cosysesPath}/Python/project/.gitignore") project/"
if [[ "${demo}" == "yes" ]]; then
  createCommand+=" && cp $(printf '%q' "${cosysesPath}/Python/demo/database.py") $(printf '%q' "${cosysesPath}/Python/demo/requirements.txt") project/"
  createCommand+=" && cp -r $(printf '%q' "${cosysesPath}/${dataFramework}/demo${dataDemoSuffix}")/. project/"
else
  createCommand+=" && cp -r $(printf '%q' "${cosysesPath}/${dataFramework}/project${dataProjectSuffix}")/. project/"
fi
createCommand+=" && printf '${dataPackage}~=${dataVersion}.0\n${dataRequirements}' >> project/requirements.txt"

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
if declare -F writeSettings > /dev/null; then
  writeSettings
fi

waitForDatabase

if [[ "${demo}" == "yes" ]] && [[ -f "${appPath}/database.py" ]]; then
  echo "Creating tables of the demo"
  runWithEnv ".venv/bin/python database.py"
fi

if [[ "${mode}" == "production" ]]; then
  serviceCommand=$(productionCommand)
else
  serviceCommand=$(developmentCommand)
fi

createService "${serviceCommand}" \
  --environmentFile "${envFile}" \
  --description "${serviceName} (${dataFramework})" \
  --writtenBy "cosyses ${dataFramework}"
