#!/bin/bash -e

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Creates a Hanami project in a directory, or takes over the project the directory already has. Installs its gems into
vendor/bundle, writes its settings to .env, migrates the database and runs it with Puma as a service. Ruby has to be
installed (cosyses Ruby 4.0); with a database host the PostgreSQL server has to be running and the database and its user
have to exist.

A new project comes without hanami-assets (which needs Node.js) and with tests for Minitest. The variables in .env are
exported to the application (the file is read by bash): DATABASE_URL (postgres://user:password@host:port/name) and
APP_HOSTS (the host names a new project answers to, separated by comma).

OPTIONS:
  --help              Show this message
  --appPath           Directory of the project
  --user              System user who owns the project and runs it, default: the owner of the directory, www-data if it
                      is root or the directory does not exist
  --mode              production or development (error pages, restarts after changes), default: production
  --hostName          Host name of the application, several separated by comma, default: localhost
  --port              HTTP port, default: 2300
  --databaseHost      PostgreSQL host, default: none (a new project uses SQLite in its directory db)
  --databasePort      PostgreSQL port, default: 5432
  --databaseName      Database name, default: hanami
  --databaseUser      Database user, default: hanami
  --databasePassword  Database password
  --demo              Create a new project with a demo start page and a form (yes/no), default: no
  --serviceName       Name of the service, default: hanami, "-" for no service
  --start             Start (or restart) the service now (yes/no), default: yes

Example: ${scriptFileName} --appPath /var/www/hanami --hostName www.example.com
EOF
}

if [[ -z "${cosysesPath}" ]]; then
  >&2 echo "No cosyses path exported!"
  echo ""
  exit 1
fi

# Set by the version specific install.sh which sources this script
if [[ -z "${hanamiVersion}" ]] || [[ -z "${hanamiRubyVersion}" ]]; then
  >&2 echo "No Hanami and Ruby version specified!"
  echo ""
  exit 1
fi

appPath=
user=
mode=
hostName=
port=
databaseHost=
databasePort=
databaseName=
databaseUser=
databasePassword=
demo=
serviceName=
start=
source "${cosysesPath}/prepare-parameters.sh"

frameworkName="hanami"
frameworkPort="2300"
source "${cosysesPath}/Cosyses/framework.sh"

rubyVersion=$(ruby -e 'print RUBY_VERSION' 2>/dev/null || true)
if [[ -z "${rubyVersion}" ]] || [[ "$(printf '%s\n' "${hanamiRubyVersion}" "${rubyVersion}" | sort -V | head -n 1)" != "${hanamiRubyVersion}" ]]; then
  >&2 echo "Hanami ${hanamiVersion} needs Ruby ${hanamiRubyVersion} or newer, install it first (e.g. cosyses Ruby 4.0)"
  exit 1
fi

# To build the gems with native extensions (puma, pg)
install-package build-essential
install-package libpq-dev

if [[ -n "${databaseHost}" ]]; then
  databaseType="postgres"
else
  databaseType="sqlite"
fi

# Hanami itself is installed next to the project only to create it, the gems of the project go to vendor/bundle
createCommand="export GEM_HOME=\"\${PWD}/gems\" BUNDLE_PATH=vendor/bundle"
createCommand+=" && gem install hanami --version '~> ${hanamiVersion}.0' --no-document"
createCommand+=" && gems/bin/hanami new project --name=main --database=${databaseType} --test=minitest --skip-assets --skip-mailer --skip-git"
createCommand+=" && cp -r $(printf '%q' "${cosysesPath}/Hanami/project")/. project/"
# The .env of Hanami is meant for the repository and everyone can read it, here it gets the password of the database
createCommand+=" && printf 'DATABASE_URL=sqlite://db/main.sqlite\n' > project/.env && chmod 640 project/.env"
createCommand+=" && printf '\n# Refuses requests for other host names and forms of other sites\ngem \"rack-protection\", \"~> 4.2\"\n' >> project/Gemfile"
if [[ "${demo}" == "yes" ]]; then
  createCommand+=" && rm project/test/requests/root_test.rb"
  createCommand+=" && cp -r $(printf '%q' "${cosysesPath}/Hanami/demo")/. project/"
fi

cosyses \
  --applicationName Cosyses \
  --applicationScript create-project.sh \
  --appPath "${appPath}" \
  --projectFile Gemfile \
  --createCommand "${createCommand}" \
  --user "${user}"

createEnvFile
setEnvValue APP_HOSTS "${hostName},localhost,127.0.0.1"
if [[ -n "${databaseHost}" ]]; then
  # The name of the adapter in Sequel, which Hanami uses, is postgres
  setEnvValue DATABASE_URL "postgres:$(databaseUrl | cut -d : -f 2-)"
fi

waitForDatabase

if [[ -d "${appPath}/config/db" ]]; then
  echo "Migrating database"
  # Without writing config/db/structure.sql, which needs the programs of the database. In the environment development
  # Hanami would also migrate the database of the tests (<name>_test), which does not have to exist
  runInApp env HANAMI_ENV=production bash -c 'set -a; source .env; set +a; exec bundle exec hanami db migrate --no-dump'
fi

if [[ "${mode}" == "production" ]]; then
  serviceCommand="exec bundle exec puma --config config/puma.rb"
else
  serviceCommand="exec bundle exec hanami server --host 0.0.0.0 --port ${port}"
fi

createService "export HANAMI_ENV=${mode} HANAMI_PORT=${port}; ${serviceCommand}" \
  --environmentFile "${envFile}" \
  --description "${serviceName} (Hanami)" \
  --writtenBy "cosyses Hanami"
