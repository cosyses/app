#!/bin/bash -e

# Sourced by the version specific install.sh, which sets the versions before: phpFrameworkVersion, phpFrameworkPhpVersion and
# mezzioSkeletonVersion

# Used by the sourced script
# shellcheck disable=SC2034
{
phpFramework="Mezzio"
phpExtensions="mbstring,xml"
phpPublicPath="public"
phpVariables="APP_ENV and with a database host DATABASE_URL (postgresql://user:password@host:port/name)"
frameworkName="mezzio"
}

createProjectCommand()
{
  local command
  command="composer create-project --no-interaction 'mezzio/mezzio-skeleton:~${mezzioSkeletonVersion}.0' project"
  command+=" && composer require --working-dir project --no-interaction --with-all-dependencies 'mezzio/mezzio:~${phpFrameworkVersion}.0'"
  if [[ "${demo}" == "yes" ]]; then
    command+=" && composer require --working-dir project --no-interaction 'mezzio/mezzio-twigrenderer:^2.17'"
    command+=" && rm -r project/src/App project/test/AppTest && mkdir project/src/App"
    command+=" && cp $(printf '%q' "${cosysesPath}/PHP/web/demo/Notes.php") project/src/App/"
  fi
  # The skeleton always loads this package, which is only installed in development
  local tooling='\\Mezzio\\Tooling\\ConfigProvider::class'
  command+=" && sed -i 's/^    ${tooling},$/    class_exists(${tooling}) ? ${tooling} : (fn(): array => []),/' project/config/config.php"
  echo "${command}"
}

configureProject()
{
  setEnvValue APP_ENV "${mode}"
  if [[ -n "${databaseHost}" ]]; then
    setEnvValue DATABASE_URL "$(databaseUrl)"
  fi
}

# Projects of the skeleton show errors and read their configuration again with every request in development mode
prepareProject()
{
  if [[ "${mode}" == "development" ]]; then
    if [[ -x "${appPath}/vendor/bin/laminas-development-mode" ]]; then
      runInApp vendor/bin/laminas-development-mode enable
    fi
  else
    # What "laminas-development-mode disable" does, which is not installed in production
    runInApp rm -f config/development.config.php config/autoload/development.local.php
  fi
  # Written with the next request
  runInApp rm -f data/cache/config-cache.php
}

developmentCommand()
{
  echo "exec php -S 0.0.0.0:${port} -t public"
}

source "${cosysesPath}/PHP/web/install-base.sh"
