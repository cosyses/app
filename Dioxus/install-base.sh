#!/bin/bash -e

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Creates a Dioxus project for the web (Rust, rendered on a server and continued in the browser) in a directory, or takes
over the project with a server part (fullstack) the directory already has. Downloads its crates, writes its settings to
.env, builds it and runs it as a service. Rust with the library for WebAssembly and the Dioxus CLI have to be installed
(cosyses Rust 1.100, cosyses RustWasm 1.100, cosyses DioxusCLI ${dioxusVersion}).

The variables in .env are exported to the application (the file is read by bash): IP, PORT and with a database host
DATABASE_URL (postgresql://user:password@host:port/name).

OPTIONS:
  --help              Show this message
  --appPath           Directory of the project
  --user              System user who owns the project and runs it, default: the owner of the directory, www-data if it
                      is root or the directory does not exist
  --mode              production (builds with --release and runs the server) or development (dx serve, shows changes in
                      the browser), default: production
  --hostName          Host name of the application, not used by Dioxus
  --port              HTTP port, default: 8080
  --databaseHost      PostgreSQL host, default: none
  --databasePort      PostgreSQL port, default: 5432
  --databaseName      Database name, default: dioxus
  --databaseUser      Database user, default: dioxus
  --databasePassword  Database password
  --demo              Create a new project with a demo start page and a form, which keeps its entries in the database, or
                      in memory without one (yes/no), default: no
  --serviceName       Name of the service, default: dioxus, "-" for no service
  --start             Start (or restart) the service now (yes/no), default: yes

Example: ${scriptFileName} --appPath /var/www/dioxus --port 8080
EOF
}

if [[ -z "${cosysesPath}" ]]; then
  >&2 echo "No cosyses path exported!"
  echo ""
  exit 1
fi

# Set by the version specific install.sh which sources this script
if [[ -z "${dioxusVersion}" ]]; then
  >&2 echo "No version of Dioxus specified!"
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

frameworkName="dioxus"
frameworkPort="8080"
source "${cosysesPath}/Cosyses/framework.sh"

if [[ ! -x "$(command -v cargo)" ]] || [[ ! -d "$(rustc --print target-libdir --target wasm32-unknown-unknown)" ]]; then
  >&2 echo "Rust with the library for WebAssembly is needed, install it first (cosyses Rust 1.100, cosyses RustWasm 1.100)"
  exit 1
fi
if [[ ! -x "$(command -v dx)" ]]; then
  >&2 echo "The Dioxus CLI is needed, install it first (cosyses DioxusCLI ${dioxusVersion})"
  exit 1
fi
if [[ "$(dx --version)" != "dioxus ${dioxusVersion}."* ]]; then
  >&2 echo "Dioxus ${dioxusVersion} needs a Dioxus CLI of the same version, install it first (cosyses DioxusCLI ${dioxusVersion})"
  exit 1
fi

createCommand="cp -r $(printf '%q' "${cosysesPath}/Dioxus/project") project"
if [[ "${demo}" == "yes" ]]; then
  # The notes are kept like in the demo applications of the other Rust frameworks
  createCommand+=" && cp $(printf '%q' "${cosysesPath}/Rust/web/demo/rustfmt.toml") project/"
  createCommand+=" && cp $(printf '%q' "${cosysesPath}/Rust/web/demo/src/notes.rs") project/src/"
  createCommand+=" && cp -r $(printf '%q' "${cosysesPath}/Dioxus/demo")/. project/"
  if [[ -n "${dioxusDemoSuffix}" ]]; then
    createCommand+=" && cp -r $(printf '%q' "${cosysesPath}/Dioxus/demo-${dioxusDemoSuffix}")/. project/"
  fi
fi
createCommand+=" && cd project && sed -i 's/DIOXUS_VERSION/${dioxusVersion}/' Cargo.toml && cargo generate-lockfile"

cosyses \
  --applicationName Cosyses \
  --applicationScript create-project.sh \
  --appPath "${appPath}" \
  --projectFile Cargo.toml \
  --createCommand "${createCommand}" \
  --user "${user}"

createEnvFile
setEnvValue IP "0.0.0.0"
setEnvValue PORT "${port}"
if [[ -n "${databaseHost}" ]]; then
  setEnvValue DATABASE_URL "$(databaseUrl)"
fi

waitForDatabase

webOption="--web"
if [[ "${dioxusVersion}" == "0.6" ]]; then
  webOption="--platform web"
fi

echo "Building project"
if [[ "${mode}" == "production" ]]; then
  programName=$(runInApp cargo metadata --no-deps --format-version 1 | jq -r '[.packages[].targets[] | select(.kind | index("bin")) | .name] | first')
  serverFile="target/dx/${programName}/release/web/server"
  if [[ -f "${appPath}/${serverFile}" ]]; then
    # dx writes into the file, which fails while the program runs. The running one keeps the old file this way
    runInApp cp -p "${serverFile}" "${serverFile}.new"
    runInApp mv "${serverFile}.new" "${serverFile}"
  fi
  # shellcheck disable=SC2086
  runInApp dx build ${webOption} --release
  serviceCommand="exec $(printf '%q' "${serverFile}")"
else
  # The first build can take minutes, which the start of the service would not wait for
  # shellcheck disable=SC2086
  runInApp dx build ${webOption}
  serviceCommand="exec dx serve ${webOption} --addr 0.0.0.0 --port ${port} --interactive false --open false"
fi

createService "${serviceCommand}" \
  --environmentFile "${envFile}" \
  --description "${serviceName} (Dioxus)" \
  --writtenBy "cosyses Dioxus"
