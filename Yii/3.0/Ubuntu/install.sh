#!/bin/bash -e

# The packages of Yii 3 have versions of their own, 3.0 is the generation. The version of its project template is below
phpFramework="Yii"
phpFrameworkVersion="3.0"
phpFrameworkPhpVersion="8.2"
phpExtensions="curl,intl,mbstring,xml"
phpPublicPath="public"
phpVariables="APP_ENV, APP_DEBUG and with a database host DATABASE_URL (postgresql://user:password@host:port/name)"
frameworkName="yii"

createProjectCommand()
{
  local command="composer create-project --no-interaction 'yiisoft/app:~1.4.0' project"
  if [[ "${demo}" == "yes" ]]; then
    command+=" && composer require --working-dir project --no-interaction 'yiisoft/db:^2.1' 'yiisoft/db-pgsql:^2.1' 'yiisoft/db-sqlite:^2.1'"
  fi
  echo "${command}"
}

configureProject()
{
  if [[ "${mode}" == "development" ]]; then
    setEnvValue APP_ENV "dev"
    setEnvValue APP_DEBUG "true"
  else
    setEnvValue APP_ENV "prod"
    setEnvValue APP_DEBUG "false"
  fi
  if [[ -n "${databaseHost}" ]]; then
    setEnvValue DATABASE_URL "$(databaseUrl)"
  fi
}

developmentCommand()
{
  echo "exec php -S 0.0.0.0:${port} -t public public/index.php"
}

source "${cosysesPath}/PHP/web/install-base.sh"
