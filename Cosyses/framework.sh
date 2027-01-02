#!/bin/bash -e

# Sourced by the framework routines (e.g. Django/install-base.sh) after their options were read: checks the options all
# of them share, sets their defaults and provides the functions below. The routine sets before:
#   frameworkName  default name of the service, the database and its user, e.g. django
#   frameworkPort  default HTTP port
#   frameworkOutdated  optional, name and version of a framework that gets no security fixes anymore, for a warning
#   frameworkPythonVersion  optional, the only version of Python a framework is used with, if it does not work with newer
#                           ones, e.g. 3.13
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

# Stops the service, if an earlier installation created it
stopService()
{
  if [[ ! -f "/usr/local/bin/${serviceName}-start" ]]; then
    return 0
  fi
  if [[ -x "/usr/local/lib/stop/50-${serviceName}.sh" ]]; then
    "/usr/local/lib/stop/50-${serviceName}.sh"
  elif [[ ! -f /.dockerenv ]]; then
    systemctl stop "${serviceName}"
  fi
}

# A development server watches and writes files of the project (e.g. in node_modules), which breaks an installation next
# to it. createService starts it again. A service in production mode runs until its replacement is ready
if [[ "${start}" == "yes" ]] && grep -qs "COSYSES_MODE=development" "/usr/local/bin/${serviceName}-start"; then
  stopService
fi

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

# Runs a shell command in the project as the project user, with the variables of the env file
runWithEnv()
{
  runInApp bash -c "set -ea; source $(printf '%q' "${envFile}"); set +a; ${1}"
}

# Prints the command of the newest Python installed, python3 may be the older one of the distribution. Fails if it is
# older than the version. With frameworkPythonVersion only that one is used
newestPython()
{
  local command
  if [[ -n "${frameworkPythonVersion}" ]]; then
    if [[ ! -x "$(command -v "python${frameworkPythonVersion}")" ]]; then
      >&2 echo "Python ${frameworkPythonVersion} is needed, newer versions do not work. Install it first (cosyses Python ${frameworkPythonVersion})"
      return 1
    fi
    echo "python${frameworkPythonVersion}"
    return 0
  fi
  command=$(compgen -c python3. | grep -E '^python3\.[0-9]+$' | sort -Vu | tail -n 1 || true)
  if [[ -z "${command}" ]] || [[ "$(printf '%s\n' "${1}" "${command#python}" | sort -V | head -n 1)" != "${1}" ]]; then
    >&2 echo "Python ${1} or newer is needed, install it first (e.g. cosyses Python 3.14)"
    return 1
  fi
  echo "${command}"
}

# Prints the command that installs the packages of a Python project, for create-project.sh: with frameworkPythonVersion
# instead of the newest Python, otherwise nothing (create-project.sh has its own command then)
pythonInstallCommand()
{
  if [[ -n "${frameworkPythonVersion}" ]]; then
    echo "if [[ ! -x .venv/bin/python ]]; then python${frameworkPythonVersion} -m venv .venv; fi; .venv/bin/python -m pip install --disable-pip-version-check -r requirements.txt"
  fi
}

# Fails if there is no Node.js of the version or newer
requireNode()
{
  local version
  version=$(node --version 2>/dev/null || true)
  if [[ -z "${version}" ]] || [[ "$(printf '%s\n' "${1}" "${version#v}" | sort -V | head -n 1)" != "${1}" ]]; then
    >&2 echo "Node.js ${1} or newer is needed, install it first (e.g. cosyses Node.js 26.13)"
    return 1
  fi
}

# Fails if Bun is missing or older than the version
requireBun()
{
  local version
  version=$(bun --version 2>/dev/null || true)
  if [[ -z "${version}" ]] || [[ "$(printf '%s\n' "${1}" "${version}" | sort -V | head -n 1)" != "${1}" ]]; then
    >&2 echo "Bun ${1} or newer is needed, install it first (e.g. cosyses Bun 1.5)"
    return 1
  fi
}

# Fails if there is no server for the built files of a project without a server of its own
requireSirv()
{
  if [[ ! -x "$(command -v sirv)" ]]; then
    >&2 echo "The production mode needs sirv to serve the built files, install it first (cosyses Sirv 3.0)"
    return 1
  fi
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

# Prints the warning about a framework without security fixes. Only needed by routines without createService, at the end
# of the installation, where it is not overlooked
warnAboutOutdated()
{
  if [[ -n "${frameworkOutdated}" ]]; then
    >&2 echo "Warning: ${frameworkOutdated} gets no security fixes anymore and has known vulnerabilities. Use it only for projects that can not be updated yet!"
  fi
}

# Creates (and starts) the service with the command, further arguments are passed on to service.sh
createService()
{
  local command="${1}"
  shift
  warnAboutOutdated
  if [[ "${serviceName}" == "-" ]]; then
    return 0
  fi
  cosyses \
    --applicationName Cosyses \
    --applicationScript service.sh \
    --name "${serviceName}" \
    --path "${appPath}" \
    --command "export COSYSES_MODE=${mode}; ${command}" \
    --user "${user}" \
    --home "${userHome}" \
    --start "${start}" \
    "$@"
}
