#!/bin/bash -e

# Sourced by the framework routines (e.g. Django/install-base.sh) after their options were read: checks the options all
# of them share, sets their defaults and provides the functions below. The routine sets before:
#   frameworkName  default name of the service, the database and its user, e.g. django
#   frameworkPort  default HTTP port
# and defines usage(). Sets userHome (see user-home.sh) and envFile.

if [[ -z "${cosysesPath}" ]]; then
  >&2 echo "No cosyses path exported!"
  echo ""
  exit 1
fi

if [[ -z "${frameworkName}" ]] || [[ -z "${frameworkPort}" ]]; then
  >&2 echo "No framework name and port specified!"
  echo ""
  exit 1
fi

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
  port="${frameworkPort}"
fi

if [[ -z "${databasePort}" ]]; then
  databasePort="5432"
fi

if [[ -z "${databaseName}" ]]; then
  databaseName="${frameworkName}"
fi

if [[ -z "${databaseUser}" ]]; then
  databaseUser="${frameworkName}"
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
  serviceName="${frameworkName}"
fi

if [[ -z "${start}" ]]; then
  start="yes"
fi

source "${cosysesPath}/Cosyses/user-home.sh"

envFile="${appPath}/.env"

# Creates the env file, readable only for the project user and its group
createEnvFile()
{
  echo "Writing settings to: ${envFile}"
  if [[ ! -f "${envFile}" ]]; then
    install -o "${user}" -g "$(id -gn "${user}")" -m 0640 /dev/null "${envFile}"
  fi
}

# Sets a variable in the env file and keeps the others, everything behind the = is the value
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

# Whether the env file has a value for the variable
hasEnvValue()
{
  grep -qE "^${1}=.+" "${envFile}"
}

# Prints the URL of the PostgreSQL database. User, password and name are percent-encoded, so the URL has no characters
# that the readers of env files (dotenv, bash, ...) treat differently
databaseUrl()
{
  jq -rn \
    --arg user "${databaseUser}" \
    --arg password "${databasePassword}" \
    --arg host "${databaseHost}:${databasePort}" \
    --arg name "${databaseName}" \
    '"postgresql://\($user | @uri):\($password | @uri)@\($host)/\($name | @uri)"'
}

# Runs a program with its arguments in the project as the project user
runInApp()
{
  (cd "${appPath}" && runuser -u "${user}" -- env HOME="${userHome}" LANG="${LANG:-C.UTF-8}" "$@" 2>&1)
}

# Waits up to a minute for the database, if there is one
waitForDatabase()
{
  local try
  if [[ -z "${databaseHost}" ]]; then
    return 0
  fi
  echo "Waiting for database: ${databaseHost}:${databasePort}"
  for ((try = 1; try <= 60; try++)); do
    if (echo > "/dev/tcp/${databaseHost}/${databasePort}") 2>/dev/null; then
      return 0
    fi
    sleep 1
  done
  >&2 echo "Database not available: ${databaseHost}:${databasePort}"
  return 1
}

# Creates (and starts) the service with the command, further arguments are passed on to service.sh
createService()
{
  local command="${1}"
  shift
  if [[ "${serviceName}" == "-" ]]; then
    return 0
  fi
  cosyses \
    --applicationName Cosyses \
    --applicationScript service.sh \
    --name "${serviceName}" \
    --path "${appPath}" \
    --command "${command}" \
    --user "${user}" \
    --home "${userHome}" \
    --start "${start}" \
    "$@"
}
