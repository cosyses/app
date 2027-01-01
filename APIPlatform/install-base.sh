#!/bin/bash -e

# Sourced by the version specific install.sh, which sets the versions before: phpFrameworkVersion, phpFrameworkPhpVersion and
# symfonyVersion

phpFramework="APIPlatform"
phpExtensions="intl,mbstring,xml"
phpPublicPath="public"
phpVariables="APP_ENV, APP_SECRET and DEFAULT_URI (both kept if they are set) and with a database host DATABASE_URL"
# .env has the defaults of a Symfony project and belongs into its repository
phpEnvFile=".env.local"
frameworkName="apiplatform"

createProjectCommand()
{
  local packages="'api-platform/symfony:~${phpFrameworkVersion}.0' 'api-platform/doctrine-orm:~${phpFrameworkVersion}.0'"
  if [[ "${phpFrameworkVersion}" == "4.0" ]]; then
    # Its packages accept newer versions of each other, which do not work together. This one contains them all
    packages="'api-platform/core:~4.0.0'"
  fi
  echo "composer create-project --no-interaction 'symfony/skeleton:${symfonyVersion}.*' project" \
    "&& composer config --working-dir project extra.symfony.allow-contrib true" \
    "&& composer config --working-dir project extra.symfony.docker false" \
    "&& composer require --working-dir project --no-interaction ${packages}" \
    "symfony/orm-pack symfony/twig-bundle symfony/asset symfony/validator symfony/security-bundle symfony/expression-language nelmio/cors-bundle" \
    "&& composer require --working-dir project --no-interaction --dev symfony/test-pack"
}

# Composer clears the cache of the project after the installation, which needs the packages of the environment
installVariables()
{
  if [[ "${mode}" == "production" ]]; then
    echo "APP_ENV=prod"
  fi
}

configureProject()
{
  local url
  if [[ "${mode}" == "development" ]]; then
    setEnvValue APP_ENV "dev"
  else
    setEnvValue APP_ENV "prod"
  fi
  if ! hasEnvValue APP_SECRET; then
    setEnvValue APP_SECRET "$(php -r 'echo bin2hex(random_bytes(32));')"
  fi
  if ! hasEnvValue DEFAULT_URI; then
    if [[ "${hostName}" == "localhost" ]]; then
      setEnvValue DEFAULT_URI "http://localhost:${port}"
    else
      setEnvValue DEFAULT_URI "http://${hostName}"
    fi
  fi
  if [[ -n "${databaseHost}" ]]; then
    url=$(databaseUrl)
    if grep -qs "resolve:DATABASE_URL" "${appPath}/config/packages/doctrine.yaml"; then
      # Symfony replaces %name% in the value then, two percent signs stand for one
      url="${url//%/%%}"
    fi
    # Doctrine does not ask the server for its version and treats all from 12 on the same. Quoted because bash reads the
    # file
    setEnvValue DATABASE_URL "'${url}?serverVersion=16&charset=utf8'"
  elif [[ "${demo}" == "yes" ]] && ! hasEnvValue DATABASE_URL; then
    setEnvValue DATABASE_URL "sqlite:///${appPath}/var/app.db"
  fi
}

prepareProject()
{
  runWithEnv "php bin/console cache:clear"
  if hasEnvValue DATABASE_URL; then
    runWithEnv "php bin/console doctrine:migrations:migrate --no-interaction --allow-no-migration"
  fi
}

developmentCommand()
{
  echo "exec php -S 0.0.0.0:${port} -t public"
}

source "${cosysesPath}/PHP/web/install-base.sh"
