#!/bin/bash -e

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Creates a Phoenix project (with LiveView, the default of Phoenix) in a directory, or takes over the project the directory
already has. Fetches its packages, writes its settings to .env, compiles it, migrates the database, builds the assets and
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
  --databaseName      Database name, default: phoenix
  --databaseUser      Database user, default: phoenix
  --databasePassword  Database password
  --demo              Create a new project with a demo start page and a form, without Tailwind CSS (yes/no), default: no
  --live              Build the page of the demo with LiveView, which shows new notes in all open browsers (yes/no),
                      default: no
  --serviceName       Name of the service, default: phoenix, "-" for no service
  --start             Start (or restart) the service now (yes/no), default: yes

Example: ${scriptFileName} --appPath /var/www/phoenix --hostName www.example.com --https yes --databaseHost localhost --databasePassword secret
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

frameworkName="phoenix"
frameworkPort="4000"
source "${cosysesPath}/Cosyses/framework.sh"

if [[ -z "${https}" ]]; then
  https="no"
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
createCommand+=" && mix phx.new project --app app --module App --database ${databaseType} --no-install --no-version-check"
if [[ "${demo}" == "yes" ]]; then
  createCommand+=" --no-tailwind"
fi
createCommand+=" && rm -rf project/.git"
createCommand+=" && cat ${projectPath}/prod.exs >> project/config/prod.exs"
createCommand+=" && cat ${projectPath}/runtime.exs >> project/config/runtime.exs"
if [[ "${databaseType}" == "postgres" ]]; then
  createCommand+=" && cat ${projectPath}/runtime-postgres.exs >> project/config/runtime.exs"
fi
if [[ "${demo}" == "yes" ]]; then
  createCommand+=" && cp -r ${demoPath}/common/. project/"
  if [[ "${live}" == "yes" ]]; then
    createCommand+=" && rm -r project/lib/app_web/controllers/page_controller.ex project/lib/app_web/controllers/page_html.ex project/lib/app_web/controllers/page_html"
    createCommand+=" && cp -r ${demoPath}/live/. project/"
  else
    createCommand+=" && cp -r ${demoPath}/page/. project/"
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
  --description "${serviceName} (Phoenix)" \
  --writtenBy "cosyses Phoenix"
