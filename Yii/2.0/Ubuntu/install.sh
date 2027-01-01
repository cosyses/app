#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
phpFramework="Yii"
phpFrameworkVersion="2.0"
phpFrameworkPhpVersion="8.2"
phpExtensions="curl,intl,mbstring,xml"
phpPublicPath="web"
phpVariables="YII_ENV, YII_DEBUG, COOKIE_VALIDATION_KEY (kept if it is set) and with a database host DATABASE_URL (postgresql://user:password@host:port/name)"
phpDemoPath="demo-2"
frameworkName="yii"
}

createProjectCommand()
{
  local command
  command="composer create-project --no-interaction 'yiisoft/yii2-app-basic:~2.0.0' project"
  # The files of the template have fixed values (always development, a MySQL database), these read them from .env
  command+=" && cp -r $(printf '%q' "${cosysesPath}/Yii/project-2")/. project/"
  command+=" && printf '\n\n/.env\n' >> project/.gitignore"
  # Everyone may write into them, but only the user of the project has to
  command+=" && chmod 0750 project/runtime && chmod 0755 project/web/assets"
  if [[ "${demo}" == "yes" ]]; then
    # The template has a sign in with fixed passwords (admin/admin) and a contact form, the demo needs neither
    command+=" && (cd project && rm -r assets commands mail models views widgets web/css web/images web/js tests/Acceptance tests/Acceptance.suite.yml tests/Functional tests/Support/MailerBootstrap.php tests/Unit tests/Unit.suite.yml"
    command+=" && sed -i -E '/<file>(assets|commands|mail)</d' phpcs.xml.dist"
    command+=" && sed -i -E -e 's/- assets$/- migrations/' -e '/- (commands|mail|widgets|tests\/Acceptance|tests\/Unit)$/d' -e '/^    ignoreErrors:$/,+1d' phpstan.neon)"
  fi
  echo "${command}"
}

configureProject()
{
  if [[ "${mode}" == "development" ]]; then
    setEnvValue YII_ENV "dev"
    setEnvValue YII_DEBUG "true"
  else
    setEnvValue YII_ENV "prod"
    setEnvValue YII_DEBUG "false"
  fi
  if ! hasEnvValue COOKIE_VALIDATION_KEY; then
    setEnvValue COOKIE_VALIDATION_KEY "$(php -r 'echo bin2hex(random_bytes(32));')"
  fi
  if [[ -n "${databaseHost}" ]]; then
    setEnvValue DATABASE_URL "$(databaseUrl)"
  elif [[ "${demo}" == "yes" ]] && ! hasEnvValue DATABASE_URL; then
    setEnvValue DATABASE_URL "sqlite:@app/runtime/app.db"
  fi
}

prepareProject()
{
  if hasEnvValue DATABASE_URL && [[ -d "${appPath}/migrations" ]]; then
    runWithEnv "php yii migrate --interactive=0"
  fi
}

developmentCommand()
{
  echo "exec php -S 0.0.0.0:${port} -t web web/router.php"
}

source "${cosysesPath}/PHP/web/install-base.sh"
