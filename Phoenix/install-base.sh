#!/bin/bash -e

# Creates and runs a Phoenix project. Sourced by the version specific install.sh of Phoenix, which sets phoenixVersion and
# phoenixElixirVersion, and by those of frameworks that are installed into a Phoenix project (e.g. Ash/install-base.sh),
# which also set:
#   phoenixFramework     name of the framework, e.g. Ash
#   frameworkName        default name of the service, the database and its user, e.g. ash
#   phoenixSetup         function that prints the commands, separated by &&, which add the framework to the new project.
#                        They run in its directory, $1 is postgres or sqlite3
#   phoenixDemoSetup     the same for the demo application, after its files were copied
# They do not have the demo with LiveView (--live).
phoenixFramework="${phoenixFramework:-Phoenix}"
frameworkName="${frameworkName:-phoenix}"

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Creates a ${phoenixFramework} project (Phoenix with LiveView, its default) in a directory, or takes over the project the
directory already has. Fetches its packages, writes its settings to .env, compiles it, migrates the database, builds the assets and
runs it as a service with mix phx.server. Elixir has to be installed (cosyses Erlang 29.2 and cosyses Elixir 1.20); with
a database host, the PostgreSQL database and its user have to exist.

The variables in .env are exported to the application: PORT, PHX_HOST, PHX_HTTPS, SECRET_KEY_BASE (kept if it is set) and
DATABASE_URL, or DATABASE_PATH for a new project without database host. A new project reads all of them, an existing one
has to read them itself (config/runtime.exs of Phoenix does, except PHX_HTTPS).

OPTIONS:
  --help              Show this message
  --appPath           Directory of the project
  --user              System user who owns the project and runs it, default: the owner of the directory, www-data if it
                      is root or the directory does not exist
  --mode              production or development (error pages, reloads changed files), default: production
  --hostName          Host name of the application, LiveView only accepts connections of its pages, default: localhost
  --port              HTTP port, default: 4000
  --https             Whether a server in front of the application offers it with HTTPS (yes/no): Phoenix then redirects
                      requests with HTTP and writes links with HTTPS. Only in production, default: no
  --databaseHost      PostgreSQL host, default: none (a new project uses SQLite in its directory)
  --databasePort      PostgreSQL port, default: 5432
  --databaseName      Database name, default: ${frameworkName}
  --databaseUser      Database user, default: ${frameworkName}
  --databasePassword  Database password
  --demo              Create a new project with a demo start page and a form, without Tailwind CSS (yes/no), default: no
  --live              Build the page of the demo with LiveView, which shows new notes in all open browsers (yes/no),
                      only for Phoenix without a further framework, default: no
  --serviceName       Name of the service, default: ${frameworkName}, "-" for no service
  --start             Start (or restart) the service now (yes/no), default: yes

Example: ${scriptFileName} --appPath /var/www/${frameworkName} --hostName www.example.com --https yes --databaseHost localhost --databasePassword secret
EOF
}

if [[ -z "${cosysesPath}" ]]; then
  >&2 echo "No cosyses path exported!"
  echo ""
  exit 1
fi

# Set by the version specific install.sh which sources this script
if [[ -z "${phoenixVersion}" ]] || [[ -z "${phoenixElixirVersion}" ]]; then
  >&2 echo "No Phoenix and Elixir version specified!"
  echo ""
  exit 1
fi

appPath=
user=
mode=
hostName=
port=
https=
databaseHost=
databasePort=
databaseName=
databaseUser=
databasePassword=
demo=
live=
serviceName=
start=
source "${cosysesPath}/prepare-parameters.sh"

frameworkPort="4000"
source "${cosysesPath}/Cosyses/framework.sh"

if [[ -z "${https}" ]]; then
  https="no"
fi
if [[ "${live}" == "yes" ]] && [[ "${phoenixFramework}" != "Phoenix" ]]; then
  >&2 echo "The demo of ${phoenixFramework} has no page with LiveView (--live)"
  exit 1
fi

elixirVersion=$(elixir --short-version 2>/dev/null || true)
if [[ -z "${elixirVersion}" ]] || [[ "$(printf '%s\n' "${phoenixElixirVersion}" "${elixirVersion}" | sort -V | head -n 1)" != "${phoenixElixirVersion}" ]]; then
  >&2 echo "Phoenix ${phoenixVersion} needs Elixir ${phoenixElixirVersion} or newer, install it first (e.g. cosyses Erlang 29.2 and cosyses Elixir 1.20)"
  exit 1
fi

# New projects fetch their icons and daisyUI with Git
install-package git
# For packages with native code (e.g. SQLite, bcrypt) that have no compiled version for the system
install-package build-essential
if [[ "${mode}" == "development" ]]; then
  # Tells the browser about changed files
  install-package inotify-tools
  mixEnv="dev"
else
  mixEnv="prod"
fi

if [[ -n "${databaseHost}" ]]; then
  databaseType="postgres"
else
  databaseType="sqlite3"
fi

projectPath=$(printf '%q' "${cosysesPath}/Phoenix/project")
demoPath=$(printf '%q' "${cosysesPath}/Phoenix/demo")
createCommand="mix local.hex --force --if-missing"
createCommand+=" && mix archive.install hex phx_new '~> ${phoenixVersion}.0' --force"
createCommand+=" && mix phx.new project --app app --module App --database ${databaseType} --no-install"
if [[ "${phoenixVersion}" != "1.7" ]]; then
  createCommand+=" --no-version-check"
fi
if [[ "${demo}" == "yes" ]]; then
  createCommand+=" --no-tailwind"
fi
createCommand+=" && rm -rf project/.git"
if [[ "${phoenixVersion}" == "1.7" ]] && [[ "${demo}" != "yes" ]]; then
  # Version 0.2 of the package can not download Tailwind CSS anymore: it refuses the longer certificate chain of GitHub
  createCommand+=" && sed -i 's/{:tailwind, \"~> 0.2.0\"/{:tailwind, \"~> 0.5.3\"/' project/mix.exs && grep -qF '{:tailwind, \"~> 0.5.3\"' project/mix.exs"
fi
if [[ -n "${phoenixSetup}" ]]; then
  createCommand+=" && (cd project && $("${phoenixSetup}" "${databaseType}"))"
fi
createCommand+=" && cat ${projectPath}/prod.exs >> project/config/prod.exs"
createCommand+=" && cat ${projectPath}/runtime.exs >> project/config/runtime.exs"
if [[ "${phoenixVersion}" == "1.7" ]]; then
  createCommand+=" && cat ${projectPath}-1.7/prod.exs >> project/config/prod.exs"
  createCommand+=" && cat ${projectPath}-1.7/runtime.exs >> project/config/runtime.exs"
fi
if [[ "${databaseType}" == "postgres" ]]; then
  createCommand+=" && cat ${projectPath}/runtime-postgres.exs >> project/config/runtime.exs"
fi
if [[ "${demo}" == "yes" ]]; then
  createCommand+=" && cp -r ${demoPath}/common/. project/"
  if [[ "${phoenixVersion}" == "1.7" ]]; then
    createCommand+=" && cp -r ${demoPath}-1.7/. project/"
    createCommand+=" && sed -i 's,/assets/js/app.js,/assets/app.js,' project/lib/app_web/components/layouts/root.html.heex"
    # The formatter of this version wants a line for each of them
    createCommand+=" && sed -i -E 's,^( *)(<dt.*</dt>)(<dd.*)\$,\1\2\n\1\3,' project/lib/app_web/components/notes_components.ex"
  fi
  if [[ "${live}" == "yes" ]]; then
    createCommand+=" && rm -r project/lib/app_web/controllers/page_controller.ex project/lib/app_web/controllers/page_html.ex project/lib/app_web/controllers/page_html"
    createCommand+=" && cp -r ${demoPath}/live/. project/"
  else
    createCommand+=" && cp -r ${demoPath}/page/. project/"
  fi
  if [[ -n "${phoenixDemoSetup}" ]]; then
    createCommand+=" && (cd project && $("${phoenixDemoSetup}" "${databaseType}"))"
  fi
fi

installCommand="mix local.hex --force --if-missing && mix local.rebar --force --if-missing && mix deps.get"
if [[ "${mode}" == "production" ]]; then
  installCommand+=" --only prod"
fi

cosyses \
  --applicationName Cosyses \
  --applicationScript create-project.sh \
  --appPath "${appPath}" \
  --projectFile mix.exs \
  --createCommand "${createCommand}" \
  --installCommand "${installCommand}" \
  --user "${user}"

createEnvFile
setEnvValue PORT "${port}"
setEnvValue PHX_HOST "${hostName}"
setEnvValue PHX_HTTPS "${https}"
if ! hasEnvValue SECRET_KEY_BASE; then
  setEnvValue SECRET_KEY_BASE "$(od -An -v -tx1 -N64 /dev/urandom | tr -d ' \n')"
fi
if [[ -n "${databaseHost}" ]]; then
  setEnvValue DATABASE_URL "$(databaseUrl)"
elif grep -q ":ecto_sqlite3" "${appPath}/mix.exs" && ! hasEnvValue DATABASE_PATH; then
  setEnvValue DATABASE_PATH "$(printf '%q' "${appPath}/app_prod.db")"
fi

waitForDatabase

echo "Compiling project"
runWithEnv "MIX_ENV=${mixEnv} mix compile"

if grep -q ":ecto_sqlite3" "${appPath}/mix.exs"; then
  runWithEnv "MIX_ENV=${mixEnv} mix ecto.create"
fi
if grep -q ":ecto_sql" "${appPath}/mix.exs"; then
  echo "Migrating database"
  runWithEnv "MIX_ENV=${mixEnv} mix ecto.migrate"
fi

if grep -q '"assets.deploy"' "${appPath}/mix.exs"; then
  echo "Building assets"
  if [[ "${mode}" == "production" ]]; then
    runWithEnv "MIX_ENV=${mixEnv} mix assets.deploy"
  else
    runWithEnv "MIX_ENV=${mixEnv} mix do assets.setup + assets.build"
  fi
fi

createService "MIX_ENV=${mixEnv} exec mix phx.server" \
  --environmentFile "${envFile}" \
  --description "${serviceName} (${phoenixFramework})" \
  --writtenBy "cosyses ${phoenixFramework}"
