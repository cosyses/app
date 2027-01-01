#!/bin/bash -e

# Sourced by the version specific install.sh, which sets the versions before: phpFrameworkVersion, phpFrameworkPhpVersion

phpFramework="Slim"
phpExtensions="mbstring,xml"
phpPublicPath="public"
phpVariables="APP_ENV and with a database host DATABASE_URL (postgresql://user:password@host:port/name)"
frameworkName="slim"

createProjectCommand()
{
  local command
  command="cp -r $(printf '%q' "${cosysesPath}/Slim/project") project"
  command+=" && composer require --working-dir project --no-interaction 'slim/slim:~${phpFrameworkVersion}.0' 'slim/psr7:^1.7' 'slim/twig-view:^3.4'"
  command+=" && composer require --working-dir project --no-interaction --dev phpunit/phpunit"
  if [[ "${demo}" == "yes" ]]; then
    command+=" && cp $(printf '%q' "${cosysesPath}/PHP/web/demo/Notes.php") project/src/"
  fi
  echo "${command}"
}

configureProject()
{
  setEnvValue APP_ENV "${mode}"
  if [[ -n "${databaseHost}" ]]; then
    setEnvValue DATABASE_URL "$(databaseUrl)"
  fi
}

developmentCommand()
{
  echo "exec php -S 0.0.0.0:${port} -t public"
}

source "${cosysesPath}/PHP/web/install-base.sh"
