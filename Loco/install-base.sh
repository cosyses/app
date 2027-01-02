#!/bin/bash -e

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Creates a project with Loco (Rust, with SeaORM, accounts and pages rendered by the server) with its generator in a
directory, or takes over the Loco project the directory already has. Writes its settings to .env, builds it and runs it
as a service, which also migrates the database. Rust has to be installed (cosyses Rust 1.100), for the development mode
also Watchexec (cosyses Watchexec 2.10).

The variables in .env are exported to the application (the file is read by bash): PORT, BINDING, HOST, JWT_SECRET, the
MAILER_ variables and with a database host DATABASE_URL. The files in config read them.

OPTIONS:
  --help              Show this message
  --appPath           Directory of the project
  --user              System user who owns the project and runs it, default: the owner of the directory, www-data if it
                      is root or the directory does not exist
  --mode              production (builds with --release and runs the program) or development (builds and starts again
                      after changes), default: production
  --hostName          Host name of the application, for the links in its mails, default: localhost
  --port              HTTP port, default: 5150
  --databaseHost      PostgreSQL host, default: none (a new project uses SQLite in its directory)
  --databasePort      PostgreSQL port, default: 5432
  --databaseName      Database name, default: loco
  --databaseUser      Database user, default: loco
  --databasePassword  Database password
  --demo              Create a new project with a demo start page and a form (yes/no), default: no
  --serviceName       Name of the service, default: loco, "-" for no service
  --start             Start (or restart) the service now (yes/no), default: yes

Example: ${scriptFileName} --appPath /var/www/loco --databaseHost localhost --databasePassword secret
EOF
}

if [[ -z "${cosysesPath}" ]]; then
  >&2 echo "No cosyses path exported!"
  echo ""
  exit 1
fi

# Set by the version specific install.sh which sources this script
if [[ -z "${locoVersion}" ]] || [[ -z "${locoRustVersion}" ]]; then
  >&2 echo "No version of Loco and Rust specified!"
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

frameworkName="loco"
frameworkPort="5150"
source "${cosysesPath}/Cosyses/framework.sh"

rustVersion=$(rustc --version 2>/dev/null | cut -d ' ' -f 2 || true)
if [[ -z "${rustVersion}" ]] || [[ "$(printf '%s\n' "${locoRustVersion}" "${rustVersion}" | sort -V | head -n 1)" != "${locoRustVersion}" ]]; then
  >&2 echo "Loco ${locoVersion} needs Rust ${locoRustVersion} or newer, install it first (e.g. cosyses Rust 1.100)"
  exit 1
fi
if [[ "${mode}" == "development" ]] && [[ ! -x "$(command -v watchexec)" ]]; then
  >&2 echo "The development mode needs Watchexec, install it first (cosyses Watchexec 2.10)"
  exit 1
fi

# The database is a feature of the program, which is chosen when the project is created
databaseType="sqlite"
if [[ -n "${databaseHost}" ]]; then
  databaseType="postgres"
fi
# The generator is only needed once, it is built in the temporary directory
createCommand="cargo install --quiet --locked --root generator --target-dir generator/target 'loco@~${locoVersion}.0'"
createCommand+=" && generator/bin/loco new --name app --path . --db ${databaseType} --bg async --assets serverside --allow-in-git-repo < /dev/null"
createCommand+=" && mv app project"
if [[ -n "${locoProjectSuffix}" ]]; then
  createCommand+=" && cp -r $(printf '%q' "${cosysesPath}/Loco/project-${locoProjectSuffix}")/. project/"
  # Its settings for development have a fixed port and only listen on localhost. Those for production are not in Git,
  # although they contain no secrets
  createCommand+=" && sed -i -E -e 's/^  port: 5150\$/  port: {{ get_env(name=\"PORT\", default=\"5150\") }}\n  binding: {{ get_env(name=\"BINDING\", default=\"localhost\") }}/'"
  createCommand+=" -e 's|^  host: http://localhost\$|  host: {{ get_env(name=\"HOST\", default=\"http://localhost\") }}|' project/config/development.yaml"
  createCommand+=" && sed -i '/^\*\*\/config\/production\.yaml\$/d' project/.gitignore"
fi
if [[ "${demo}" == "yes" ]]; then
  createCommand+=" && cp -r $(printf '%q' "${cosysesPath}/Loco/demo")/. project/"
  if [[ -n "${locoProjectSuffix}" ]]; then
    createCommand+=" && cp -r $(printf '%q' "${cosysesPath}/Loco/demo-${locoProjectSuffix}")/. project/"
    # The route, and the table that tests empty before they start
    createCommand+=" && sed -i -e 's/^\( *\)\.add_route(controllers::auth::routes())/\1.add_route(controllers::page::routes())\n&/'"
    createCommand+=" -e 's/^\( *\)truncate_table(db, users::Entity).await?;/&\n\1truncate_table(db, crate::models::_entities::notes::Entity).await?;/' project/src/app.rs"
  fi
fi
createCommand+=" && printf '/.env\n' >> project/.gitignore && cd project && cargo generate-lockfile"

cosyses \
  --applicationName Cosyses \
  --applicationScript create-project.sh \
  --appPath "${appPath}" \
  --projectFile Cargo.toml \
  --createCommand "${createCommand}" \
  --user "${user}"

# Sets a variable in the env file, unless it has a value already
setMissingValue()
{
  if ! hasEnvValue "${1}"; then
    setEnvValue "${1}" "${2}"
  fi
}

createEnvFile
setEnvValue PORT "${port}"
setMissingValue BINDING "0.0.0.0"
setMissingValue HOST "http://${hostName:-localhost}"
setMissingValue JWT_SECRET "$(head -c 48 /dev/urandom | base64 -w 0 | tr '+/' '-_')"
# The production mode does not start without these variables, even if the application sends no mails
setMissingValue MAILER_HOST "localhost"
setMissingValue MAILER_USER "loco"
setMissingValue MAILER_PASSWORD "loco"
if [[ -n "${databaseHost}" ]]; then
  setEnvValue DATABASE_URL "$(databaseUrl)"
elif [[ "${mode}" == "production" ]]; then
  # The development mode has a default of its own
  setMissingValue DATABASE_URL "sqlite://app_production.sqlite?mode=rwc"
fi

waitForDatabase

packageName=$(runInApp cargo metadata --no-deps --offline --format-version 1 | jq -r '[.packages[] | .default_run // empty] + [.packages[].targets[] | select(.kind | index("bin")) | .name] | first')

echo "Building project"
if [[ "${mode}" == "production" ]]; then
  runInApp cargo build --release
  serviceCommand="exec target/release/$(printf '%q' "${packageName}") start --environment production"
else
  # The first build can take minutes, which the start of the service would not wait for
  runInApp cargo build
  serviceCommand="exec watchexec --restart --exts rs,toml,html,css,yaml,ftl --ignore 'target/**' -- cargo run -- start --environment development"
fi

createService "${serviceCommand}" \
  --environmentFile "${envFile}" \
  --description "${serviceName} (Loco)" \
  --writtenBy "cosyses Loco"
