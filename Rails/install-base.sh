#!/bin/bash -e

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Creates a Ruby on Rails project in a directory, or takes over the project the directory already has. Installs its gems
into vendor/bundle, writes its settings to .env, migrates the database, compiles the assets and runs it with Puma as a
service. Ruby has to be installed (cosyses Ruby 4.0); a PostgreSQL server has to be running and the database and its user
have to exist.

A new project reads its settings from .env (config/boot.rb): SECRET_KEY_BASE, APP_HOSTS and APP_DATABASE_HOST, _PORT,
_NAME, _USER, _PASSWORD. Its tests use a database of their own, <name>_test. An existing project gets the same variables
in .env, but has to read them itself. New projects come without Solid Cache, Queue and Cable, which need three more
databases.

OPTIONS:
  --help              Show this message
  --appPath           Directory of the project
  --user              System user who owns the project and runs it, default: the owner of the directory, www-data if it
                      is root or the directory does not exist
  --mode              production or development (error pages, reloads changed files), default: production. In production
                      Rails expects a server with HTTPS in front of it and only sends its cookies there
  --hostName          Comma separated host names of the application, localhost is always added, default: localhost
  --port              HTTP port, default: 3000
  --databaseHost      PostgreSQL host, default: none (a new project uses SQLite in its directory storage)
  --databasePort      PostgreSQL port, default: 5432
  --databaseName      Database name, default: rails
  --databaseUser      Database user, default: rails
  --databasePassword  Database password
  --demo              Create a new project with a demo start page and a form (yes/no), default: no
  --serviceName       Name of the service, default: rails, "-" for no service
  --start             Start (or restart) the service now (yes/no), default: yes

Example: ${scriptFileName} --appPath /var/www/rails --hostName www.example.com --databaseHost localhost --databasePassword secret
EOF
}

if [[ -z "${cosysesPath}" ]]; then
  >&2 echo "No cosyses path exported!"
  echo ""
  exit 1
fi

# Set by the version specific install.sh which sources this script
if [[ -z "${railsVersion}" ]] || [[ -z "${railsRubyVersion}" ]]; then
  >&2 echo "No Rails and Ruby version specified!"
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

frameworkName="rails"
frameworkPort="3000"
source "${cosysesPath}/Cosyses/framework.sh"

rubyVersion=$(ruby -e 'print RUBY_VERSION' 2>/dev/null || true)
if [[ -z "${rubyVersion}" ]] || [[ "$(printf '%s\n' "${railsRubyVersion}" "${rubyVersion}" | sort -V | head -n 1)" != "${railsRubyVersion}" ]]; then
  >&2 echo "Rails ${railsVersion} needs Ruby ${railsRubyVersion} or newer, install it first (e.g. cosyses Ruby 4.0)"
  exit 1
fi

# To build the gems with native extensions (pg, psych)
install-package build-essential
install-package libpq-dev
install-package libyaml-dev
# The time zones Rails reads
install-package tzdata

if [[ -n "${databaseHost}" ]]; then
  databaseType="postgresql"
else
  databaseType="sqlite3"
fi

# Rails itself is installed next to the project only to create it, the gems of the project go to vendor/bundle
createCommand="export GEM_HOME=\"\${PWD}/gems\" BUNDLE_PATH=vendor/bundle"
createCommand+=" && gem install rails --version '~> ${railsVersion}.0' --no-document"
createCommand+=" && gems/bin/rails new project --name=app --database=${databaseType} --skip-git --skip-docker --skip-kamal --skip-ci --skip-solid"
if [[ "${railsVersion}" == "8.0" ]]; then
  # Rails 8.0 passes options that version 3 of the gem json does not know anymore
  createCommand+=" && printf '\n# Rails 8.0 does not work with version 3\ngem \"json\", \"~> 2.21\"\n' >> project/Gemfile"
  createCommand+=" && (cd project && bundle install)"
fi
createCommand+=" && cp $(printf '%q' "${cosysesPath}/Rails/project/.gitignore") project/"
createCommand+=" && cp $(printf '%q' "${cosysesPath}/Rails/project/hosts.rb") project/config/initializers/"
createCommand+=" && cat $(printf '%q' "${cosysesPath}/Rails/project/boot.rb") >> project/config/boot.rb"
if [[ "${databaseType}" == "postgresql" ]]; then
  createCommand+=" && cp $(printf '%q' "${cosysesPath}/Rails/project/database.yml") project/config/"
  if [[ "${railsVersion}" == "8.0" ]]; then
    # Its name before Rails 8.1
    createCommand+=" && sed -i 's/^  max_connections:/  pool:/' project/config/database.yml"
  fi
else
  # Without Solid Cache and the others the file for the production mode is only a comment
  createCommand+=" && sed -i 's,^  # database: path/to/persistent/storage/production.sqlite3$,  database: storage/production.sqlite3,' project/config/database.yml"
fi
if [[ "${demo}" == "yes" ]]; then
  createCommand+=" && cp -r $(printf '%q' "${cosysesPath}/Rails/demo")/. project/"
  if [[ "${railsVersion}" == "8.0" ]]; then
    createCommand+=" && sed -i 's/Migration\[8\.1\]/Migration[8.0]/' project/db/migrate/20260101000000_create_notes.rb"
  fi
fi

cosyses \
  --applicationName Cosyses \
  --applicationScript create-project.sh \
  --appPath "${appPath}" \
  --projectFile Gemfile \
  --createCommand "${createCommand}" \
  --user "${user}"

createEnvFile
if ! hasEnvValue SECRET_KEY_BASE; then
  setEnvValue SECRET_KEY_BASE "$(ruby -r securerandom -e 'print SecureRandom.hex(64)')"
fi
setEnvValue APP_HOSTS "${hostName},localhost"
if [[ -n "${databaseHost}" ]]; then
  setEnvValue APP_DATABASE_HOST "${databaseHost}"
  setEnvValue APP_DATABASE_PORT "${databasePort}"
  setEnvValue APP_DATABASE_NAME "${databaseName}"
  setEnvValue APP_DATABASE_USER "${databaseUser}"
  setEnvValue APP_DATABASE_PASSWORD "${databasePassword}"
fi

waitForDatabase

echo "Migrating database"
runInApp env RAILS_ENV="${mode}" bin/rails db:migrate

if [[ "${mode}" == "production" ]]; then
  echo "Compiling assets"
  runInApp env RAILS_ENV="${mode}" bin/rails assets:precompile
fi

# Puma directly, "rails server" would refuse to start when the container was killed and left its pid file
createService "RAILS_ENV=${mode} PORT=${port} exec bundle exec puma" \
  --description "${serviceName} (Ruby on Rails)" \
  --writtenBy "cosyses Rails"
