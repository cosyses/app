#!/bin/bash -e

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Creates a Flask project with Gunicorn in a directory, or takes over the project the directory already has (with a
requirements.txt). Installs its packages into the environment .venv of the project, writes its settings to .env and runs
it as a service. Python has to be installed (cosyses Python 3.14).

The variables in .env are exported to the application (the file is read by bash): SECRET_KEY and with a database host
DATABASE_URL (postgresql://user:password@host:port/name).

OPTIONS:
  --help              Show this message
  --appPath           Directory of the project
  --user              System user who owns the project and runs it, default: the owner of the directory, www-data if it
                      is root or the directory does not exist
  --module            Module and name of the application, default: app:app (app in app.py)
  --mode              production (Gunicorn) or development (debug mode and the reloading development server),
                      default: production
  --hostName          Host name of the application, not used by Flask
  --port              HTTP port, default: 5000
  --databaseHost      PostgreSQL host, default: none
  --databasePort      PostgreSQL port, default: 5432
  --databaseName      Database name, default: flask
  --databaseUser      Database user, default: flask
  --databasePassword  Database password
  --demo              Create a new project with a demo start page and a form, which keeps its entries in the database, or
                      in SQLite (app.db) without one (yes/no), default: no
  --serviceName       Name of the service, default: flask, "-" for no service
  --start             Start (or restart) the service now (yes/no), default: yes

Example: ${scriptFileName} --appPath /var/www/flask --port 5000
EOF
}

if [[ -z "${cosysesPath}" ]]; then
  >&2 echo "No cosyses path exported!"
  echo ""
  exit 1
fi

# Set by the version specific install.sh which sources this script
if [[ -z "${flaskVersion}" ]] || [[ -z "${flaskPythonVersion}" ]]; then
  >&2 echo "No Flask and Python version specified!"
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

frameworkName="flask"
frameworkPort="5000"
source "${cosysesPath}/Cosyses/framework.sh"

if [[ -z "${module}" ]]; then
  module="app:app"
fi

pythonCommand=$(newestPython "${flaskPythonVersion}")

createCommand="mkdir project && cp $(printf '%q' "${cosysesPath}/Python/project/.gitignore") project/"
if [[ "${demo}" == "yes" ]]; then
  createCommand+=" && cp -r $(printf '%q' "${cosysesPath}/Python/demo")/. $(printf '%q' "${cosysesPath}/Flask/demo")/. project/"
else
  createCommand+=" && cp -r $(printf '%q' "${cosysesPath}/Flask/project")/. project/"
fi
createCommand+=" && printf 'flask~=${flaskVersion}.0\ngunicorn>=27.0,<28\n' >> project/requirements.txt"

cosyses \
  --applicationName Cosyses \
  --applicationScript create-project.sh \
  --appPath "${appPath}" \
  --projectFile requirements.txt \
  --createCommand "${createCommand}" \
  --user "${user}"

createEnvFile
if ! hasEnvValue SECRET_KEY; then
  setEnvValue SECRET_KEY "$("${pythonCommand}" -c 'import secrets; print(secrets.token_urlsafe(50))')"
fi
if [[ -n "${databaseHost}" ]]; then
  setEnvValue DATABASE_URL "$(databaseUrl)"
fi

waitForDatabase

if [[ "${demo}" == "yes" ]] && [[ -f "${appPath}/database.py" ]]; then
  echo "Creating tables of the demo"
  runWithEnv ".venv/bin/python database.py"
fi

if [[ "${mode}" == "production" ]]; then
  serviceCommand="exec .venv/bin/gunicorn $(printf '%q' "${module}") --bind 0.0.0.0:${port} --workers 2"
else
  serviceCommand="exec .venv/bin/flask --app $(printf '%q' "${module}") run --debug --host 0.0.0.0 --port ${port}"
fi

createService "${serviceCommand}" \
  --environmentFile "${envFile}" \
  --description "${serviceName} (Flask)" \
  --writtenBy "cosyses Flask"
