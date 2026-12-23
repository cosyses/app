#!/bin/bash -e

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Creates a Django project with Gunicorn, WhiteNoise and the PostgreSQL driver in a directory, or takes over the project
the directory already has. Installs its packages into the environment .venv of the project, writes its settings to
.env, migrates the database, collects the static files and runs it as a service. Python has to be installed (cosyses
Python 3.14); a PostgreSQL server has to be running and the database and its user have to exist.

A new project reads its settings from .env (config/settings.py). An existing project gets the same variables
(DJANGO_SECRET_KEY, DJANGO_DEBUG, DJANGO_ALLOWED_HOSTS, DJANGO_DATABASE_HOST, ...) in .env, but has to read them itself.

OPTIONS:
  --help              Show this message
  --appPath           Directory of the project
  --user              System user who owns the project and runs it, default: the owner of the directory, www-data if it
                      is root or the directory does not exist
  --projectName       Python package with the settings, default: config
  --mode              production (Gunicorn) or development (debug mode and the reloading development server),
                      default: production
  --hostName          Comma separated host names of the application, localhost is always added, default: localhost
  --port              HTTP port, default: 8000
  --databaseHost      PostgreSQL host, default: none (SQLite in db.sqlite3 of the project)
  --databasePort      PostgreSQL port, default: 5432
  --databaseName      Database name, default: django
  --databaseUser      Database user, default: django
  --databasePassword  Database password
  --adminUser         Creates this user for the admin (/admin/) if it does not exist, default: none
  --adminPassword     Password of the admin user
  --demo              Add a demo application with a start page, a form and its admin to a new project (yes/no),
                      default: no
  --serviceName       Name of the service, default: django, "-" for no service
  --start             Start (or restart) the service now (yes/no), default: yes

Example: ${scriptFileName} --appPath /var/www/django --hostName www.example.com --databaseHost localhost --databasePassword secret
EOF
}

if [[ -z "${cosysesPath}" ]]; then
  >&2 echo "No cosyses path exported!"
  echo ""
  exit 1
fi

# Set by the version specific install.sh which sources this script
if [[ -z "${djangoVersion}" ]] || [[ -z "${djangoPythonVersion}" ]]; then
  >&2 echo "No Django and Python version specified!"
  echo ""
  exit 1
fi

appPath=
user=
projectName=
mode=
hostName=
port=
databaseHost=
databasePort=
databaseName=
databaseUser=
databasePassword=
adminUser=
adminPassword=
demo=
serviceName=
start=
source "${cosysesPath}/prepare-parameters.sh"

if [[ -z "${appPath}" ]]; then
  >&2 echo "No app path specified!"
  usage
  exit 1
fi

if [[ -z "${user}" ]]; then
  if [[ -d "${appPath}" ]]; then
    user=$(stat -L -c '%U' "${appPath}")
  fi
  if [[ -z "${user}" ]] || [[ "${user}" == "root" ]] || [[ "${user}" == "UNKNOWN" ]]; then
    user="www-data"
  fi
fi

if ! id "${user}" > /dev/null 2>&1; then
  >&2 echo "User: ${user} does not exist!"
  exit 1
fi

if [[ -z "${projectName}" ]]; then
  projectName="config"
fi

if [[ ! "${projectName}" =~ ^[a-zA-Z_][a-zA-Z0-9_]*$ ]]; then
  >&2 echo "Invalid project name: ${projectName}, use letters, digits and _"
  exit 1
fi

if [[ -z "${mode}" ]]; then
  mode="production"
fi

if [[ "${mode}" != "production" ]] && [[ "${mode}" != "development" ]]; then
  >&2 echo "Invalid mode: ${mode}, use production or development"
  exit 1
fi

if [[ -z "${hostName}" ]]; then
  hostName="localhost"
fi

if [[ -z "${port}" ]]; then
  port="8000"
fi

if [[ -z "${databasePort}" ]]; then
  databasePort="5432"
fi

if [[ -z "${databaseName}" ]]; then
  databaseName="django"
fi

if [[ -z "${databaseUser}" ]]; then
  databaseUser="django"
fi

if [[ -n "${databaseHost}" ]] && [[ -z "${databasePassword}" ]]; then
  >&2 echo "No database password specified!"
  usage
  exit 1
fi

if [[ -n "${adminUser}" ]] && [[ -z "${adminPassword}" ]]; then
  >&2 echo "No admin password specified!"
  usage
  exit 1
fi

if [[ -z "${demo}" ]]; then
  demo="no"
fi

if [[ -z "${serviceName}" ]]; then
  serviceName="django"
fi

if [[ -z "${start}" ]]; then
  start="yes"
fi

# The newest of the installed versions, python3 may be the older one of the distribution
pythonCommand=$(compgen -c python3. | grep -E '^python3\.[0-9]+$' | sort -Vu | tail -n 1 || true)
if [[ -z "${pythonCommand}" ]] || [[ "$(printf '%s\n' "${djangoPythonVersion}" "${pythonCommand#python}" | sort -V | head -n 1)" != "${djangoPythonVersion}" ]]; then
  >&2 echo "Django ${djangoVersion} needs Python ${djangoPythonVersion} or newer, install it first (e.g. cosyses Python 3.14)"
  exit 1
fi

newProject="no"
if [[ ! -f "${appPath}/manage.py" ]]; then
  newProject="yes"
fi

# The requirements are written by this script, so an existing project without them is not changed
if [[ "${newProject}" == "no" ]] && [[ ! -f "${appPath}/requirements.txt" ]]; then
  >&2 echo "No requirements.txt found in: ${appPath}"
  exit 1
fi

createCommand="${pythonCommand} -m venv environment"
createCommand+=" && environment/bin/pip install --disable-pip-version-check --quiet 'django~=${djangoVersion}.0'"
createCommand+=" && mkdir project && environment/bin/django-admin startproject ${projectName} project"
createCommand+=" && cp $(printf '%q' "${cosysesPath}/Django/project/requirements.txt") $(printf '%q' "${cosysesPath}/Django/project/.gitignore") project/"
createCommand+=" && echo 'django~=${djangoVersion}.0' >> project/requirements.txt"
createCommand+=" && cat $(printf '%q' "${cosysesPath}/Django/project/settings.py") >> project/${projectName}/settings.py"
if [[ "${demo}" == "yes" ]]; then
  createCommand+=" && cp -r $(printf '%q' "${cosysesPath}/Django/demo") project/demo"
  createCommand+=" && printf '\nINSTALLED_APPS.append(\"demo\")\n' >> project/${projectName}/settings.py"
  createCommand+=" && printf '\nfrom django.urls import include\n\nurlpatterns.append(path(\"\", include(\"demo.urls\")))\n' >> project/${projectName}/urls.py"
fi

cosyses \
  --applicationName Cosyses \
  --applicationScript create-project.sh \
  --appPath "${appPath}" \
  --projectFile requirements.txt \
  --createCommand "${createCommand}" \
  --user "${user}"

source "${cosysesPath}/Cosyses/user-home.sh"

# Runs manage.py as the project user
runManage()
{
  (cd "${appPath}" && runuser -u "${user}" -- env HOME="${userHome}" PYTHONDONTWRITEBYTECODE=1 .venv/bin/python manage.py "$@" 2>&1)
}

envFile="${appPath}/.env"

# Sets a variable in the env file, everything behind the = is the value
setEnvValue()
{
  local key="${1}"
  local value="${2}"
  local content
  content=$(grep -vE "^${key}=" "${envFile}" || true)
  {
    if [[ -n "${content}" ]]; then
      printf '%s\n' "${content}"
    fi
    printf '%s=%s\n' "${key}" "${value}"
  } > "${envFile}"
}

echo "Writing settings to: ${envFile}"
if [[ ! -f "${envFile}" ]]; then
  install -o "${user}" -g "$(id -gn "${user}")" -m 0640 /dev/null "${envFile}"
fi
if ! grep -qE "^DJANGO_SECRET_KEY=.+" "${envFile}"; then
  setEnvValue DJANGO_SECRET_KEY "$("${pythonCommand}" -c 'import secrets; print(secrets.token_urlsafe(50))')"
fi
if [[ "${mode}" == "development" ]]; then
  setEnvValue DJANGO_DEBUG yes
else
  setEnvValue DJANGO_DEBUG no
fi
setEnvValue DJANGO_ALLOWED_HOSTS "${hostName},localhost,127.0.0.1"
setEnvValue DJANGO_DATABASE_HOST "${databaseHost}"
if [[ -n "${databaseHost}" ]]; then
  setEnvValue DJANGO_DATABASE_PORT "${databasePort}"
  setEnvValue DJANGO_DATABASE_NAME "${databaseName}"
  setEnvValue DJANGO_DATABASE_USER "${databaseUser}"
  setEnvValue DJANGO_DATABASE_PASSWORD "${databasePassword}"

  echo "Waiting for database: ${databaseHost}:${databasePort}"
  for ((i = 1; i <= 60; i++)); do
    if (echo > "/dev/tcp/${databaseHost}/${databasePort}") 2>/dev/null; then
      break
    fi
    if [[ "${i}" == 60 ]]; then
      >&2 echo "Database not available: ${databaseHost}:${databasePort}"
      exit 1
    fi
    sleep 1
  done
fi

echo "Migrating database"
runManage migrate --noinput

if [[ "${mode}" == "production" ]]; then
  echo "Collecting static files"
  runManage collectstatic --noinput
fi

if [[ -n "${adminUser}" ]]; then
  if DJANGO_COSYSES_USER="${adminUser}" runManage shell -v 0 -c "import os, sys; from django.contrib.auth import get_user_model; sys.exit(0 if get_user_model().objects.filter(username=os.environ['DJANGO_COSYSES_USER']).exists() else 3)" > /dev/null; then
    echo "Admin user already exists: ${adminUser}"
  else
    echo "Creating admin user: ${adminUser}"
    DJANGO_SUPERUSER_PASSWORD="${adminPassword}" runManage createsuperuser --noinput --username "${adminUser}" --email "${adminUser}@localhost"
  fi
fi

if [[ "${serviceName}" != "-" ]]; then
  if [[ "${mode}" == "production" ]]; then
    command=".venv/bin/gunicorn ${projectName}.wsgi --bind 0.0.0.0:${port} --workers 2"
  else
    command=".venv/bin/python manage.py runserver 0.0.0.0:${port}"
  fi

  cosyses \
    --applicationName Cosyses \
    --applicationScript service.sh \
    --name "${serviceName}" \
    --path "${appPath}" \
    --command "${command}" \
    --user "${user}" \
    --home "${userHome}" \
    --description "${serviceName} (Django)" \
    --writtenBy "cosyses Django" \
    --start "${start}"
fi
