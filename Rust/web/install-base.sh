#!/bin/bash -e

# Creates and runs a web application written in Rust. Sourced by the version specific install.sh of a framework (e.g.
# Axum/0.8/Ubuntu/install.sh), which sets before:
#   rustFramework             name of the framework and its directory, e.g. Axum
#   rustFrameworkVersion      version of the crate (major.minor), e.g. 0.8
#   rustFrameworkRustVersion  oldest Rust version a new project is built with, e.g. 1.94
#   rustPackages              commands with the crates of a new project, separated by &&, e.g. "cargo add axum@0.8"
#   rustTestPackages          the same for the tests of the demo application
#   rustDemoCommand           command that changes the files of the demo application, for older versions, default: none
#   frameworkName             default name of the service, the database and its user, e.g. axum
#   rustPortVariable          variable of .env with the HTTP port, default: PORT
#   rustSettings              array of further variables of .env (NAME=value), which are only set if they are missing
# The directory of the framework has the src/main.rs of a new project in project/ and the files of the demo application
# in demo/, which are added to those in Rust/web/demo.

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Creates a Rust project with the web framework ${rustFramework} in a directory, or takes over the project the directory
already has. Downloads its crates, writes its settings to .env, builds it and runs it as a service. Rust has to be
installed (cosyses Rust 1.100), for the development mode also Watchexec (cosyses Watchexec 2.10).

The variables in .env are exported to the application (the file is read by bash): ${rustPortVariable:-PORT} and with a
database host DATABASE_URL (postgresql://user:password@host:port/name).

OPTIONS:
  --help              Show this message
  --appPath           Directory of the project
  --user              System user who owns the project and runs it, default: the owner of the directory, www-data if it
                      is root or the directory does not exist
  --mode              production (builds with --release and runs the program) or development (builds and starts again
                      after changes, if Watchexec is installed), default: production
  --hostName          Host name of the application, not used by ${rustFramework}
  --port              HTTP port, default: 8080
  --databaseHost      PostgreSQL host, default: none
  --databasePort      PostgreSQL port, default: 5432
  --databaseName      Database name, default: ${frameworkName}
  --databaseUser      Database user, default: ${frameworkName}
  --databasePassword  Database password
  --demo              Create a new project with a demo start page and a form, which keeps its entries in the database, or
                      in memory without one (yes/no), default: no
  --serviceName       Name of the service, default: ${frameworkName}, "-" for no service
  --start             Start (or restart) the service now (yes/no), default: yes

Example: ${scriptFileName} --appPath /var/www/${frameworkName} --port 8080
EOF
}

if [[ -z "${cosysesPath}" ]]; then
  >&2 echo "No cosyses path exported!"
  echo ""
  exit 1
fi

if [[ -z "${rustFramework}" ]] || [[ -z "${rustFrameworkVersion}" ]] || [[ -z "${rustFrameworkRustVersion}" ]] || [[ -z "${rustPackages}" ]] || [[ -z "${rustTestPackages}" ]]; then
  >&2 echo "No framework, version, Rust version and packages specified!"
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

frameworkPort="8080"
source "${cosysesPath}/Cosyses/framework.sh"

rustVersion=$(rustc --version 2>/dev/null | cut -d ' ' -f 2 || true)
if [[ -z "${rustVersion}" ]] || [[ "$(printf '%s\n' "${rustFrameworkRustVersion}" "${rustVersion}" | sort -V | head -n 1)" != "${rustFrameworkRustVersion}" ]]; then
  >&2 echo "${rustFramework} ${rustFrameworkVersion} needs Rust ${rustFrameworkRustVersion} or newer, install it first (e.g. cosyses Rust 1.100)"
  exit 1
fi

createCommand="mkdir project && cp $(printf '%q' "${cosysesPath}/Rust/web/project/.gitignore") project/"
if [[ "${demo}" == "yes" ]]; then
  createCommand+=" && cp -r $(printf '%q' "${cosysesPath}/Rust/web/demo")/. $(printf '%q' "${cosysesPath}/${rustFramework}/demo")/. project/"
else
  createCommand+=" && cp -r $(printf '%q' "${cosysesPath}/${rustFramework}/project")/. project/"
fi
createCommand+=" && cd project && cargo init --quiet --name app --vcs none && ${rustPackages}"
if [[ "${demo}" == "yes" ]]; then
  createCommand+=" && cargo add --quiet sqlx@0.9 --no-default-features --features runtime-tokio,postgres,chrono"
  # With patch versions: Cargo looks for the features in the oldest version that matches, 0.4.0 has no clock
  createCommand+=" && cargo add --quiet chrono@0.4.40 --no-default-features --features clock"
  createCommand+=" && cargo add --quiet minijinja@2 && cargo add --quiet serde@1.0.200 --features derive"
  createCommand+=" && ${rustTestPackages}"
  if [[ -n "${rustDemoCommand}" ]]; then
    createCommand+=" && ${rustDemoCommand}"
  fi
fi
createCommand+=" && cargo generate-lockfile"

cosyses \
  --applicationName Cosyses \
  --applicationScript create-project.sh \
  --appPath "${appPath}" \
  --projectFile Cargo.toml \
  --createCommand "${createCommand}" \
  --user "${user}"

createEnvFile
setEnvValue "${rustPortVariable:-PORT}" "${port}"
for setting in "${rustSettings[@]}"; do
  if ! hasEnvValue "${setting%%=*}"; then
    setEnvValue "${setting%%=*}" "${setting#*=}"
  fi
done
if [[ -n "${databaseHost}" ]]; then
  setEnvValue DATABASE_URL "$(databaseUrl)"
fi

waitForDatabase

packageName=$(runInApp cargo metadata --no-deps --offline --format-version 1 | jq -r '[.packages[].targets[] | select(.kind | index("bin")) | .name] | first')

if [[ "${mode}" == "production" ]]; then
  echo "Building project"
  runInApp cargo build --release
  serviceCommand="exec target/release/$(printf '%q' "${packageName}")"
else
  # The first build can take minutes, which the start of the service would not wait for
  echo "Building project"
  runInApp cargo build
  if [[ -x "$(command -v watchexec)" ]]; then
    serviceCommand="exec watchexec --restart --exts rs,toml,html,css --ignore 'target/**' -- cargo run"
  else
    serviceCommand="exec cargo run"
  fi
fi

createService "${serviceCommand}" \
  --environmentFile "${envFile}" \
  --description "${serviceName} (${rustFramework})" \
  --writtenBy "cosyses ${rustFramework}"
