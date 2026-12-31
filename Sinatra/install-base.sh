#!/bin/bash -e

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Creates a Sinatra project with the server Puma in a directory, or takes over the project the directory already has (with
a Gemfile and a config.ru). Installs its gems into vendor/bundle, writes its settings to .env and runs it as a service.
Ruby has to be installed (cosyses Ruby 4.0).

The variables in .env are exported to the application (the file is read by bash): SESSION_SECRET, APP_HOSTS (the host
names a new project answers to, separated by comma) and with a database host DATABASE_URL
(postgresql://user:password@host:port/name).

OPTIONS:
  --help              Show this message
  --appPath           Directory of the project
  --user              System user who owns the project and runs it, default: the owner of the directory, www-data if it
                      is root or the directory does not exist
  --mode              production or development (a new project loads changed files again), default: production
  --hostName          Host name of the application, several separated by comma, default: localhost
  --port              HTTP port, default: 4567
  --databaseHost      PostgreSQL host, default: none
  --databasePort      PostgreSQL port, default: 5432
  --databaseName      Database name, default: sinatra
  --databaseUser      Database user, default: sinatra
  --databasePassword  Database password
  --demo              Create a new project with a demo start page and a form, which keeps its entries in the database, or
                      in SQLite (app.db) without one (yes/no), default: no
  --serviceName       Name of the service, default: sinatra, "-" for no service
  --start             Start (or restart) the service now (yes/no), default: yes

Example: ${scriptFileName} --appPath /var/www/sinatra --hostName www.example.com
EOF
}

if [[ -z "${cosysesPath}" ]]; then
  >&2 echo "No cosyses path exported!"
  echo ""
  exit 1
fi

# Set by the version specific install.sh which sources this script
if [[ -z "${sinatraVersion}" ]] || [[ -z "${sinatraRubyVersion}" ]]; then
  >&2 echo "No Sinatra and Ruby version specified!"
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

frameworkName="sinatra"
frameworkPort="4567"
source "${cosysesPath}/Cosyses/framework.sh"

rubyVersion=$(ruby -e 'print RUBY_VERSION' 2>/dev/null || true)
if [[ -z "${rubyVersion}" ]] || [[ "$(printf '%s\n' "${sinatraRubyVersion}" "${rubyVersion}" | sort -V | head -n 1)" != "${sinatraRubyVersion}" ]]; then
  >&2 echo "Sinatra ${sinatraVersion} needs Ruby ${sinatraRubyVersion} or newer, install it first (e.g. cosyses Ruby 4.0)"
  exit 1
fi

# To build the gems with native extensions (puma, pg)
install-package build-essential
install-package libpq-dev

createCommand="cp -r $(printf '%q' "${cosysesPath}/Sinatra/project") project"
if [[ "${demo}" == "yes" ]]; then
  createCommand+=" && cp -r $(printf '%q' "${cosysesPath}/Sinatra/demo")/. project/"
fi
createCommand+=" && printf '\ngem \"sinatra\", \"~> ${sinatraVersion}.0\"\ngem \"sinatra-contrib\", \"~> ${sinatraVersion}.0\"\n' >> project/Gemfile"

cosyses \
  --applicationName Cosyses \
  --applicationScript create-project.sh \
  --appPath "${appPath}" \
  --projectFile Gemfile \
  --createCommand "${createCommand}" \
  --user "${user}"

createEnvFile
if ! hasEnvValue SESSION_SECRET; then
  setEnvValue SESSION_SECRET "$(ruby -r securerandom -e 'print SecureRandom.hex(64)')"
fi
setEnvValue APP_HOSTS "${hostName},localhost,127.0.0.1"
if [[ -n "${databaseHost}" ]]; then
  setEnvValue DATABASE_URL "$(databaseUrl)"
fi

waitForDatabase

createService "export APP_ENV=${mode} RACK_ENV=${mode}; exec bundle exec puma --environment ${mode} --bind tcp://0.0.0.0:${port}" \
  --environmentFile "${envFile}" \
  --description "${serviceName} (Sinatra)" \
  --writtenBy "cosyses Sinatra"
