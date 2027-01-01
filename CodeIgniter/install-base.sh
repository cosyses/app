#!/bin/bash -e

# Sourced by the version specific install.sh, which sets the versions before: phpFrameworkVersion, phpFrameworkPhpVersion

phpFramework="CodeIgniter"
phpExtensions="intl,mbstring,xml"
phpPublicPath="public"
phpVariables="CI_ENVIRONMENT, app_baseURL (kept if it is set), app_indexPage and with a database host database_default_DSN"
frameworkName="codeigniter"

createProjectCommand()
{
  echo "composer create-project --no-interaction --no-install 'codeigniter4/appstarter:~${phpFrameworkVersion}.0' project" \
    "&& composer require --working-dir project --no-interaction 'codeigniter4/framework:~${phpFrameworkVersion}.0'"
}

configureProject()
{
  local url
  setEnvValue CI_ENVIRONMENT "${mode}"
  # Links without index.php
  setEnvValue app_indexPage ""
  # Behind a proxy with TLS it has to be set to https, so an existing value is kept
  if ! hasEnvValue app_baseURL; then
    if [[ "${hostName}" == "localhost" ]]; then
      setEnvValue app_baseURL "http://localhost:${port}/"
    else
      setEnvValue app_baseURL "http://${hostName}/"
    fi
  fi
  if [[ -n "${databaseHost}" ]]; then
    # CodeIgniter decodes the URL, but puts its parts unescaped into the connection string of PostgreSQL
    url=$(
      databaseUser=$(escapeConnectionValue "${databaseUser}")
      databasePassword=$(escapeConnectionValue "${databasePassword}")
      databaseName=$(escapeConnectionValue "${databaseName}")
      databaseUrl
    )
    setEnvValue database_default_DSN "Postgre:${url#postgresql:}?charset=utf8"
  elif [[ "${demo}" == "yes" ]] && ! hasEnvValue database_default_DSN; then
    # A file in writable/
    setEnvValue database_default_DBDriver "SQLite3"
    setEnvValue database_default_database "app.db"
  fi
}

# Escapes backslashes, quotes and spaces of a value for a connection string of PostgreSQL
escapeConnectionValue()
{
  printf '%s' "${1}" | sed -E "s/[\\\\' ]/\\\\&/g"
}

prepareProject()
{
  if hasEnvValue database_default_DSN || hasEnvValue database_default_DBDriver; then
    runWithEnv "php spark migrate --no-header"
  fi
}

developmentCommand()
{
  echo "exec php -S 0.0.0.0:${port} -t public"
}

source "${cosysesPath}/PHP/web/install-base.sh"
