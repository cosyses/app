#!/bin/bash -e

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Creates a Leptos project (Rust, rendered on a server with Axum and continued in the browser) in a directory, or takes
over the project with cargo-leptos the directory already has. Downloads its crates, writes its settings to .env, builds
it and runs it as a service. Rust with the library for WebAssembly and cargo-leptos have to be installed (cosyses Rust
1.100, cosyses RustWasm 1.100, cosyses CargoLeptos 0.3).

The variables in .env are exported to the application (the file is read by bash): LEPTOS_SITE_ADDR, LEPTOS_RELOAD_PORT
and with a database host DATABASE_URL (postgresql://user:password@host:port/name).

OPTIONS:
  --help              Show this message
  --appPath           Directory of the project
  --user              System user who owns the project and runs it, default: the owner of the directory, www-data if it
                      is root or the directory does not exist
  --mode              production (builds with --release and runs the program) or development (cargo leptos watch, builds
                      after changes and reloads the page), default: production
  --hostName          Host name of the application, not used by Leptos
  --port              HTTP port, default: 3000. In the development mode the browser also connects to the next port,
                      which tells it about changes
  --databaseHost      PostgreSQL host, default: none
  --databasePort      PostgreSQL port, default: 5432
  --databaseName      Database name, default: leptos
  --databaseUser      Database user, default: leptos
  --databasePassword  Database password
  --demo              Create a new project with a demo start page and a form, which keeps its entries in the database, or
                      in memory without one (yes/no), default: no
  --serviceName       Name of the service, default: leptos, "-" for no service
  --start             Start (or restart) the service now (yes/no), default: yes

Example: ${scriptFileName} --appPath /var/www/leptos --port 3000
EOF
}

if [[ -z "${cosysesPath}" ]]; then
  >&2 echo "No cosyses path exported!"
  echo ""
  exit 1
fi

# Set by the version specific install.sh which sources this script
if [[ -z "${leptosVersion}" ]] || [[ -z "${leptosAxumVersion}" ]]; then
  >&2 echo "No version of Leptos and the Axum it is made for specified!"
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

frameworkName="leptos"
frameworkPort="3000"
source "${cosysesPath}/Cosyses/framework.sh"

if [[ ! -x "$(command -v cargo)" ]] || [[ ! -d "$(rustc --print target-libdir --target wasm32-unknown-unknown)" ]]; then
  >&2 echo "Rust with the library for WebAssembly is needed, install it first (cosyses Rust 1.100, cosyses RustWasm 1.100)"
  exit 1
fi
if [[ ! -x "$(command -v cargo-leptos)" ]]; then
  >&2 echo "cargo-leptos is needed, install it first (cosyses CargoLeptos 0.3)"
  exit 1
fi

createCommand="cp -r $(printf '%q' "${cosysesPath}/Leptos/project") project"
if [[ "${demo}" == "yes" ]]; then
  # The notes are kept like in the demo applications of the other Rust frameworks
  createCommand+=" && cp $(printf '%q' "${cosysesPath}/Rust/web/demo/rustfmt.toml") project/"
  createCommand+=" && cp $(printf '%q' "${cosysesPath}/Rust/web/demo/src/notes.rs") project/src/"
  createCommand+=" && cp -r $(printf '%q' "${cosysesPath}/Leptos/demo")/. project/"
fi
createCommand+=" && cd project && sed -i -e 's/LEPTOS_VERSION/${leptosVersion}/' -e 's/AXUM_VERSION/${leptosAxumVersion}/' Cargo.toml && cargo generate-lockfile"

cosyses \
  --applicationName Cosyses \
  --applicationScript create-project.sh \
  --appPath "${appPath}" \
  --projectFile Cargo.toml \
  --createCommand "${createCommand}" \
  --user "${user}"

createEnvFile
setEnvValue LEPTOS_SITE_ADDR "0.0.0.0:${port}"
setEnvValue LEPTOS_RELOAD_PORT "$((port + 1))"
if [[ -n "${databaseHost}" ]]; then
  setEnvValue DATABASE_URL "$(databaseUrl)"
fi

waitForDatabase

echo "Building project"
if [[ "${mode}" == "production" ]]; then
  runInApp cargo leptos build --release
  # Settings cargo-leptos passes to the program in the development mode
  projectData=$(runInApp cargo metadata --no-deps --offline --format-version 1)
  projectValue()
  {
    printf '%q' "$(jq -r "first(.packages[] | select(.metadata.leptos)) | ${1}" <<< "${projectData}")"
  }
  programName=$(projectValue '.metadata.leptos["bin-target"] // first(.targets[] | select(.kind | index("bin")) | .name)')
  serviceCommand="export LEPTOS_ENV=PROD"
  serviceCommand+=" LEPTOS_OUTPUT_NAME=$(projectValue '.metadata.leptos["output-name"] // .name')"
  serviceCommand+=" LEPTOS_SITE_ROOT=$(projectValue '.metadata.leptos["site-root"] // "target/site"')"
  serviceCommand+=" LEPTOS_SITE_PKG_DIR=$(projectValue '.metadata.leptos["site-pkg-dir"] // "pkg"')"
  serviceCommand+="; exec target/release/${programName}"
else
  # The first build can take minutes, which the start of the service would not wait for
  runInApp cargo leptos build
  serviceCommand="exec cargo leptos watch"
fi

createService "${serviceCommand}" \
  --environmentFile "${envFile}" \
  --description "${serviceName} (Leptos)" \
  --writtenBy "cosyses Leptos"
