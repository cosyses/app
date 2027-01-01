#!/bin/bash -e

# Sourced by the version specific install.sh, which sets the versions before: phpFrameworkVersion, phpFrameworkPhpVersion

# Used by the sourced script
# shellcheck disable=SC2034
{
phpFramework="Hyperf"
# The skeleton includes a Redis client, which needs its extension but no server
phpExtensions="mbstring,xml,curl,redis,swoole"
phpPublicPath="public"
phpVariables="APP_ENV, SCAN_CACHEABLE, SERVER_PORT (port of new projects) and with a database host DB_*"
phpPort="9501"
frameworkName="hyperf"
}

createProjectCommand()
{
  local command
  command="composer create-project --no-interaction 'hyperf/hyperf-skeleton:~${phpFrameworkVersion}.0' project"
  command+=" && composer require --working-dir project --no-interaction 'hyperf/database-pgsql:~${phpFrameworkVersion}.0'"
  command+=" && composer require --working-dir project --no-interaction --dev 'hyperf/watcher:~${phpFrameworkVersion}.0'"
  # The port is fixed in the skeleton
  command+=" && sed -i -e \"s/'port' => 9501,/'port' => (int) env('SERVER_PORT', 9501),/\""
  command+=" -e 's/^use Swoole.Constant;$/&\n\nuse function Hyperf\\\\Support\\\\env;/' project/config/autoload/server.php"
  # Otherwise several lines per request in production, too
  command+=" && sed -i \"s/^            LogLevel::DEBUG,$/            ...(env('APP_ENV') === 'dev' ? [LogLevel::DEBUG] : []),/\" project/config/config.php"
  command+=" && chmod 640 project/.env"
  if [[ "${demo}" == "yes" ]]; then
    command+=" && composer require --working-dir project --no-interaction 'hyperf/view-engine:~${phpFrameworkVersion}.0' 'hyperf/database-sqlite:~${phpFrameworkVersion}.0'"
    command+=" && rm project/app/Controller/IndexController.php project/test/Cases/ExampleTest.php"
  fi
  echo "${command}"
}

# Quotes a value so that bash and the reader of Hyperf (phpdotenv) understand the same
envValue()
{
  if [[ "${1}" != *"'"* ]]; then
    printf "'%s'" "${1}"
  elif [[ "${1}" != *'`'* ]]; then
    printf '"%s"' "$(printf '%s' "${1}" | sed 's/[\\"$]/\\&/g')"
  else
    >&2 echo "Hyperf cannot read a value with a quote and a backtick"
    return 1
  fi
}

configureProject()
{
  local value
  if [[ "${mode}" == "production" ]]; then
    setEnvValue APP_ENV prod
    # Uses the classes prepareProject generates without looking for changes
    setEnvValue SCAN_CACHEABLE true
  else
    setEnvValue APP_ENV dev
    setEnvValue SCAN_CACHEABLE false
  fi
  setEnvValue SERVER_PORT "${port}"
  if [[ -n "${databaseHost}" ]]; then
    setEnvValue DB_DRIVER pgsql
    setEnvValue DB_HOST "${databaseHost}"
    setEnvValue DB_PORT "${databasePort}"
    value=$(envValue "${databaseName}")
    setEnvValue DB_DATABASE "${value}"
    value=$(envValue "${databaseUser}")
    setEnvValue DB_USERNAME "${value}"
    value=$(envValue "${databasePassword}")
    setEnvValue DB_PASSWORD "${value}"
    setEnvValue DB_CHARSET utf8
  elif [[ "${demo}" == "yes" ]] && ! grep -q "^DB_DRIVER=pgsql" "${envFile}"; then
    setEnvValue DB_DRIVER sqlite
    setEnvValue DB_DATABASE "$(envValue "${appPath}/runtime/app.db")"
    runInApp mkdir -p runtime
    runInApp touch runtime/app.db
  fi
}

prepareProject()
{
  local commands
  echo "Generating classes"
  commands=$(runWithEnv "SCAN_CACHEABLE=false php bin/hyperf.php list --raw")
  if [[ -d "${appPath}/migrations" ]] && grep -qE "^DB_DRIVER=(pgsql|sqlite)" "${envFile}"; then
    # The command comes with hyperf/devtool, which is not installed in production, or from config/autoload/commands.php
    if grep -qE "^migrate\s" <<< "${commands}"; then
      echo "Migrating database"
      runWithEnv "php bin/hyperf.php migrate --force"
    else
      echo "Skipping the migrations, the project has no command migrate in the mode ${mode}"
    fi
  fi
}

productionCommand()
{
  echo "exec php bin/hyperf.php start"
}

developmentCommand()
{
  echo "exec php bin/hyperf.php server:watch"
}

source "${cosysesPath}/PHP/web/install-base.sh"
