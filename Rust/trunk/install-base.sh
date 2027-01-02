#!/bin/bash -e

# Creates an application written in Rust that runs in the browser, and builds it with Trunk. Sourced by the version
# specific install.sh of a framework (e.g. Yew/0.23/Ubuntu/install.sh), which sets before:
#   trunkFramework  name of the framework and its directory, e.g. Yew
#   trunkPackages   command that adds the crates of a new project, e.g. "cargo add yew@0.23 --features csr"
#   trunkSuffix     files of an older framework in project-<suffix>/ and demo-<suffix>/, added to those of Yew, default: none
#   trunkChange     expression for sed that changes src/main.rs of a new project, default: none
#   frameworkName   default name of the service, e.g. yew

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Creates a ${trunkFramework} project (Rust for the browser, built with Trunk) in a directory, or takes over the project with
Trunk the directory already has. Downloads its crates, builds it and runs it as a service. Rust with the library for WebAssembly
and Trunk have to be installed (cosyses Rust 1.100, cosyses RustWasm 1.100, cosyses Trunk 0.22), for the production mode
also sirv, which serves the built files (cosyses Sirv 3.0, needs Node.js).

The application runs in the browser and has no server of its own, so the options for a database other frameworks have
(--databaseHost, ...) are accepted, but not used.

OPTIONS:
  --help         Show this message
  --appPath      Directory of the project
  --user         System user who owns the project and runs it, default: the owner of the directory, www-data if it is
                 root or the directory does not exist
  --mode         production (builds the project and serves the files in dist) or development (development server of
                 Trunk, builds after changes and reloads the page), default: production
  --hostName     Host name of the application, not used: the development server answers every name
  --port         HTTP port, default: 8080
  --demo         Create a new project with a demo start page and a form, which keeps its entries in the browser
                 (yes/no), default: no
  --serviceName  Name of the service, default: ${frameworkName}, "-" for no service
  --start        Start (or restart) the service now (yes/no), default: yes

Example: ${scriptFileName} --appPath /var/www/${frameworkName} --port 8080
EOF
}

if [[ -z "${cosysesPath}" ]]; then
  >&2 echo "No cosyses path exported!"
  echo ""
  exit 1
fi

# Set by the version specific install.sh which sources this script
if [[ -z "${trunkFramework}" ]]; then
  >&2 echo "No framework specified!"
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

if [[ ! -x "$(command -v cargo)" ]] || [[ ! -d "$(rustc --print target-libdir --target wasm32-unknown-unknown)" ]]; then
  >&2 echo "Rust with the library for WebAssembly is needed, install it first (cosyses Rust 1.100, cosyses RustWasm 1.100)"
  exit 1
fi
if [[ ! -x "$(command -v trunk)" ]]; then
  >&2 echo "Trunk is needed, install it first (cosyses Trunk 0.22)"
  exit 1
fi
if [[ "${mode}" == "production" ]]; then
  requireSirv
fi

createCommand="cp -r $(printf '%q' "${cosysesPath}/Yew/project") project"
if [[ -n "${trunkSuffix}" ]]; then
  createCommand+=" && sed -i 's/Yew/${trunkFramework}/' project/index.html"
  createCommand+=" && cp -r $(printf '%q' "${cosysesPath}/${trunkFramework}/project-${trunkSuffix}")/. project/"
fi
if [[ "${demo}" == "yes" ]]; then
  createCommand+=" && cp -r $(printf '%q' "${cosysesPath}/Yew/demo")/. project/"
  if [[ -n "${trunkSuffix}" ]]; then
    createCommand+=" && cp -r $(printf '%q' "${cosysesPath}/${trunkFramework}/demo-${trunkSuffix}")/. project/"
  fi
fi
if [[ -n "${trunkChange}" ]]; then
  createCommand+=" && sed -i $(printf '%q' "${trunkChange}") project/src/main.rs"
fi
createCommand+=" && cd project && cargo init --quiet --name app --vcs none && ${trunkPackages}"
if [[ "${demo}" == "yes" ]]; then
  createCommand+=" && cargo add --quiet serde@1.0.200 --features derive && cargo add --quiet serde_json@1 js-sys@0.3 wasm-bindgen@0.2"
  createCommand+=" && cargo add --quiet web-sys@0.3 --features HtmlInputElement,Storage,Window"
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
setEnvValue TRUNK_SERVE_ADDRESS "0.0.0.0"
setEnvValue TRUNK_SERVE_PORT "${port}"
setEnvValue TRUNK_SKIP_VERSION_CHECK "true"

# The first build downloads the tools of Trunk and can take minutes, which the start of the service would not wait for
echo "Building project"
if [[ "${mode}" == "production" ]]; then
  runInApp trunk build --skip-version-check --release
  serviceCommand="exec sirv dist --single --etag --host 0.0.0.0 --port ${port}"
else
  runInApp trunk build --skip-version-check
  serviceCommand="exec trunk serve"
fi

createService "${serviceCommand}" \
  --environmentFile "${envFile}" \
  --description "${serviceName} (${trunkFramework})" \
  --writtenBy "cosyses ${trunkFramework}"
