#!/bin/bash -e

# Sourced by the version specific install.sh, which sets the versions before: phpFrameworkVersion, phpFrameworkPhpVersion
# and, if the newest one does not fit, cakePhpCodeSnifferVersion

phpFramework="CakePHP"
# SQLite is used by the debug toolbar and the tests of every project
phpExtensions="intl,mbstring,xml,sqlite3"
phpPublicPath="webroot"
phpVariables="DEBUG, SECURITY_SALT (kept if it is set), in production mode APP_FULL_BASE_URL (kept if it is set) and with a database host DATABASE_URL"
frameworkName="cakephp"

createProjectCommand()
{
  local command
  command="composer create-project --no-interaction 'cakephp/app:~${phpFrameworkVersion}.0' project"
  if [[ -n "${cakePhpCodeSnifferVersion}" ]]; then
    command+=" && composer require --working-dir project --no-interaction --dev --with-all-dependencies 'cakephp/cakephp-codesniffer:~${cakePhpCodeSnifferVersion}.0'"
  fi
  echo "${command}"
}

configureProject()
{
  local parameters
  if [[ "${mode}" == "development" ]]; then
    setEnvValue DEBUG "true"
  else
    setEnvValue DEBUG "false"
    # CakePHP refuses requests for other hosts. Behind a proxy with TLS it has to be set to https, so an existing value
    # is kept
    if ! hasEnvValue APP_FULL_BASE_URL; then
      if [[ "${hostName}" == "localhost" ]]; then
        setEnvValue APP_FULL_BASE_URL "http://localhost:${port}"
      else
        setEnvValue APP_FULL_BASE_URL "http://${hostName}"
      fi
    fi
  fi
  if ! hasEnvValue SECURITY_SALT; then
    setEnvValue SECURITY_SALT "$(php -r 'echo bin2hex(random_bytes(32));')"
  fi
  if [[ -n "${databaseHost}" ]]; then
    # CakePHP only decodes the parameters of the URL, not its user and password. Quoted because bash reads the file
    parameters=$(
      jq -rn \
        --arg user "${databaseUser}" \
        --arg password "${databasePassword}" \
        --arg name "${databaseName}" \
        '"username=\($user | @uri)&password=\($password | @uri)&database=\($name | @uri)&encoding=utf8"'
    )
    setEnvValue DATABASE_URL "'postgres://${databaseHost}:${databasePort}/?${parameters}'"
  elif [[ "${demo}" == "yes" ]] && ! hasEnvValue DATABASE_URL; then
    setEnvValue DATABASE_URL "'sqlite://localhost/${appPath}/tmp/app.sqlite?encoding=utf8'"
  fi
}

prepareProject()
{
  if hasEnvValue DATABASE_URL && [[ -d "${appPath}/config/Migrations" ]]; then
    runWithEnv "php bin/cake.php migrations migrate --no-lock && php bin/cake.php cache clear _cake_model_"
  fi
}

developmentCommand()
{
  echo "exec php -S 0.0.0.0:${port} -t webroot webroot/index.php"
}

source "${cosysesPath}/PHP/web/install-base.sh"
