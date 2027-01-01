#!/bin/bash -e

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Creates a FastAPI project with Uvicorn in a directory, or takes over the project the directory already has (with a
requirements.txt). Installs its packages into the environment .venv of the project, writes its settings to .env and runs
it as a service. Python has to be installed (cosyses Python 3.14).

The variables in .env are exported to the application (the file is read by bash), with a database host DATABASE_URL
(postgresql://user:password@host:port/name).

OPTIONS:
  --help              Show this message
  --appPath           Directory of the project
  --user              System user who owns the project and runs it, default: the owner of the directory, www-data if it
                      is root or the directory does not exist
  --module            Module and name of the application, default: main:app (app in main.py)
  --mode              production or development (reloads changed files), default: production
  --hostName          Host name of the application, not used by FastAPI
  --port              HTTP port, default: 8000
  --databaseHost      PostgreSQL host, default: none
  --databasePort      PostgreSQL port, default: 5432
  --databaseName      Database name, default: fastapi
  --databaseUser      Database user, default: fastapi
  --databasePassword  Database password
  --demo              Create a new project with a demo start page and a form, which keeps its entries in the database, or
                      in SQLite (app.db) without one, and the same as a JSON API (yes/no), default: no
  --serviceName       Name of the service, default: fastapi, "-" for no service
  --start             Start (or restart) the service now (yes/no), default: yes

Example: ${scriptFileName} --appPath /var/www/fastapi --port 8000
EOF
}

if [[ -z "${cosysesPath}" ]]; then
  >&2 echo "No cosyses path exported!"
  echo ""
  exit 1
fi

# Set by the version specific install.sh which sources this script
if [[ -z "${fastapiVersion}" ]] || [[ -z "${fastapiPythonVersion}" ]]; then
  >&2 echo "No FastAPI and Python version specified!"
  echo ""
  exit 1
fi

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

frameworkName="fastapi"
frameworkPort="8000"
source "${cosysesPath}/Cosyses/framework.sh"

if [[ -z "${module}" ]]; then
  module="main:app"
fi

newestPython "${fastapiPythonVersion}" > /dev/null

createCommand="mkdir project && cp $(printf '%q' "${cosysesPath}/Python/project/.gitignore") project/"
if [[ "${demo}" == "yes" ]]; then
  createCommand+=" && cp -r $(printf '%q' "${cosysesPath}/Python/demo")/. $(printf '%q' "${cosysesPath}/FastAPI/demo")/. project/"
  createCommand+=" && printf 'python-multipart>=0.0.37\n' >> project/requirements.txt"
  # The tests of an older version need another package
  if [[ -n "${fastapiTestPackage}" ]]; then
    createCommand+=" && printf '%s\n' '-r requirements.txt' $(printf '%q' "${fastapiTestPackage}") > project/requirements-dev.txt"
  fi
else
  createCommand+=" && cp -r $(printf '%q' "${cosysesPath}/FastAPI/project")/. project/"
fi
createCommand+=" && printf 'fastapi~=${fastapiVersion}.0\nuvicorn[standard]>=0.58\n' >> project/requirements.txt"

cosyses \
  --applicationName Cosyses \
  --applicationScript create-project.sh \
  --appPath "${appPath}" \
  --projectFile requirements.txt \
  --createCommand "${createCommand}" \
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

serviceCommand="exec .venv/bin/uvicorn $(printf '%q' "${module}") --host 0.0.0.0 --port ${port}"
if [[ "${mode}" == "production" ]]; then
  serviceCommand+=" --workers 2"
else
  serviceCommand+=" --reload"
fi

createService "${serviceCommand}" \
  --environmentFile "${envFile}" \
  --description "${serviceName} (FastAPI)" \
  --writtenBy "cosyses FastAPI"
