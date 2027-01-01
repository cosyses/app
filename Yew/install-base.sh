#!/bin/bash -e

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Creates a Yew project (Rust for the browser, built with Trunk) in a directory, or takes over the project with Trunk the
directory already has. Downloads its crates, builds it and runs it as a service. Rust with the library for WebAssembly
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
  --serviceName  Name of the service, default: yew, "-" for no service
  --start        Start (or restart) the service now (yes/no), default: yes

Example: ${scriptFileName} --appPath /var/www/yew --port 8080
EOF
}

if [[ -z "${cosysesPath}" ]]; then
  >&2 echo "No cosyses path exported!"
  echo ""
  exit 1
fi

# Set by the version specific install.sh which sources this script
if [[ -z "${yewVersion}" ]]; then
  >&2 echo "No version of Yew specified!"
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

frameworkName="yew"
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
if [[ "${demo}" == "yes" ]]; then
  createCommand+=" && cp -r $(printf '%q' "${cosysesPath}/Yew/demo")/. project/"
fi
if [[ "${yewVersion}" == "0.21" ]]; then
  # The former name of the macro
  createCommand+=" && sed -i 's/^#\[component\]$/#[function_component]/' project/src/main.rs"
fi
createCommand+=" && cd project && cargo init --quiet --name app --vcs none && cargo add --quiet yew@${yewVersion} --features csr"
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
  --description "${serviceName} (Yew)" \
  --writtenBy "cosyses Yew"
