#!/bin/bash -e

# Creates and runs a web application written in Ruby with the server Puma. Sourced by the version specific install.sh of a
# framework (e.g. Roda/3.111/Ubuntu/install.sh), which sets before:
#   rubyFramework             name of the framework and its directory, e.g. Roda
#   rubyFrameworkVersion      version of its gem (major.minor), e.g. 3.111
#   rubyFrameworkRubyVersion  oldest Ruby version a new project runs with, e.g. 3.3
#   rubyGems                  array, gems of a new project with their version, e.g. "roda ~> 3.111.0"
#   rubySessionSecret         yes: .env gets a SESSION_SECRET
#   rubyDemoSuffix            suffix of a directory demo with the files that are different in an older version, e.g. -2
#   frameworkName             default name of the service, the database and its user, e.g. roda
#   frameworkPort             default port, e.g. 9292
# The directory of the framework has the app.rb and config.ru of a new project in project/ and the app.rb of the demo
# application in demo/. Everything else is in Ruby/web/project and Ruby/web/demo.

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Creates a ${rubyFramework} project with the server Puma in a directory, or takes over the project the directory already has (with
a Gemfile and a config.ru). Installs its gems into vendor/bundle, writes its settings to .env and runs it as a service.
Ruby has to be installed (cosyses Ruby 4.0).

The variables in .env are exported to the application (the file is read by bash): $(if [[ "${rubySessionSecret}" == "yes" ]]; then echo "SESSION_SECRET, "; fi)APP_HOSTS (the host
names a new project answers to, separated by comma) and with a database host DATABASE_URL
(postgresql://user:password@host:port/name).

OPTIONS:
  --help              Show this message
  --appPath           Directory of the project
  --user              System user who owns the project and runs it, default: the owner of the directory, www-data if it
                      is root or the directory does not exist
  --mode              production or development (a new project loads changed files again), default: production
  --hostName          Host name of the application, several separated by comma, default: localhost
  --port              HTTP port, default: ${frameworkPort}
  --databaseHost      PostgreSQL host, default: none
  --databasePort      PostgreSQL port, default: 5432
  --databaseName      Database name, default: ${frameworkName}
  --databaseUser      Database user, default: ${frameworkName}
  --databasePassword  Database password
  --demo              Create a new project with a demo start page and a form, which keeps its entries in the database, or
                      in SQLite (app.db) without one (yes/no), default: no
  --serviceName       Name of the service, default: ${frameworkName}, "-" for no service
  --start             Start (or restart) the service now (yes/no), default: yes

Example: ${scriptFileName} --appPath /var/www/${frameworkName} --hostName www.example.com
EOF
}

if [[ -z "${cosysesPath}" ]]; then
  >&2 echo "No cosyses path exported!"
  echo ""
  exit 1
fi

if [[ -z "${rubyFramework}" ]] || [[ -z "${rubyFrameworkVersion}" ]] || [[ -z "${rubyFrameworkRubyVersion}" ]] || [[ "${#rubyGems[@]}" -eq 0 ]]; then
  >&2 echo "No framework, version, Ruby version and gems specified!"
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

source "${cosysesPath}/Cosyses/framework.sh"

rubyVersion=$(ruby -e 'print RUBY_VERSION' 2>/dev/null || true)
if [[ -z "${rubyVersion}" ]] || [[ "$(printf '%s\n' "${rubyFrameworkRubyVersion}" "${rubyVersion}" | sort -V | head -n 1)" != "${rubyFrameworkRubyVersion}" ]]; then
  >&2 echo "${rubyFramework} ${rubyFrameworkVersion} needs Ruby ${rubyFrameworkRubyVersion} or newer, install it first (e.g. cosyses Ruby 4.0)"
  exit 1
fi

# To build the gems with native extensions (puma, pg)
install-package build-essential
install-package libpq-dev

createCommand="cp -r $(printf '%q' "${cosysesPath}/Ruby/web/project") project"
createCommand+=" && cp -r $(printf '%q' "${cosysesPath}/${rubyFramework}/project")/. project/"
if [[ "${demo}" == "yes" ]]; then
  createCommand+=" && cp -r $(printf '%q' "${cosysesPath}/Ruby/web/demo")/. $(printf '%q' "${cosysesPath}/${rubyFramework}/demo")/. project/"
  if [[ -n "${rubyDemoSuffix}" ]]; then
    createCommand+=" && cp -r $(printf '%q' "${cosysesPath}/${rubyFramework}/demo${rubyDemoSuffix}")/. project/"
  fi
fi
createCommand+=" && printf '\n' >> project/Gemfile"
for rubyGem in "${rubyGems[@]}"; do
  createCommand+=" && printf 'gem \"${rubyGem%% *}\", \"${rubyGem#* }\"\n' >> project/Gemfile"
done

cosyses \
  --applicationName Cosyses \
  --applicationScript create-project.sh \
  --appPath "${appPath}" \
  --projectFile Gemfile \
  --createCommand "${createCommand}" \
  --user "${user}"

createEnvFile
if [[ "${rubySessionSecret}" == "yes" ]] && ! hasEnvValue SESSION_SECRET; then
  setEnvValue SESSION_SECRET "$(ruby -r securerandom -e 'print SecureRandom.hex(64)')"
fi
setEnvValue APP_HOSTS "${hostName},localhost,127.0.0.1"
if [[ -n "${databaseHost}" ]]; then
  setEnvValue DATABASE_URL "$(databaseUrl)"
fi

waitForDatabase

createService "export APP_ENV=${mode} RACK_ENV=${mode}; exec bundle exec puma --environment ${mode} --bind tcp://0.0.0.0:${port}" \
  --environmentFile "${envFile}" \
  --description "${serviceName} (${rubyFramework})" \
  --writtenBy "cosyses ${rubyFramework}"
