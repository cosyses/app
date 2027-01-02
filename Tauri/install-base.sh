#!/bin/bash -e

# Creates a Tauri project and builds its package. Sourced by the version specific install.sh, which sets before:
#   tauriVersion        e.g. 2.13
#   tauriRustVersion    oldest Rust version it is built with, e.g. 1.92
#   tauriCreateVersion  version of create-tauri-app that creates a new project, e.g. 4.7
# and for an older version, which does not work with the newest crates of Tauri:
#   tauriCrates               list with the crates and versions of a new project, e.g. tauri-utils@2.1.0
#   tauriRustEdition          edition of Rust for a new project, if it does not know the one of the template, e.g. 2021
#   tauriPluginOpenerVersion  version of the plugin for links, which a project without demo has

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Creates a Tauri project (Rust, and TypeScript with Vite for the window) in a directory, or takes over the Tauri project
with npm the directory already has. Installs its packages and builds the application for Linux, the result is in the
directory src-tauri/target/release of the project. Rust and Node.js have to be installed (cosyses Rust 1.100 and cosyses
Node.js 26.13), the libraries of the system Tauri needs (WebKitGTK) are installed.

It is a desktop application, so no service is created. Packages for Windows and macOS have to be built on these systems.

OPTIONS:
  --help        Show this message
  --appPath     Directory of the project
  --user        System user who owns the project and builds it, default: the owner of the directory, www-data if it is
                root or the directory does not exist
  --name        Name of a new project, its program and its package (lower case letters, digits and -), default: tauri-app
  --identifier  Unique identifier of a new application, usually a domain in reverse order, default: com.example. and the
                name
  --target      What to build: deb (package for Debian and Ubuntu), rpm (package for Fedora and others), package (only
                the program) or - for nothing, default: deb
  --demo        Create a new project with a demo window and a form, which keeps its entries in a file of the user
                (yes/no), default: no

Example: ${scriptFileName} --appPath /var/www/tauri --name my-app --identifier com.example.my-app
EOF
}

if [[ -z "${cosysesPath}" ]]; then
  >&2 echo "No cosyses path exported!"
  echo ""
  exit 1
fi

if [[ -z "${tauriVersion}" ]] || [[ -z "${tauriRustVersion}" ]] || [[ -z "${tauriCreateVersion}" ]]; then
  >&2 echo "No version of Tauri, Rust and create-tauri-app specified!"
  echo ""
  exit 1
fi

appPath=
user=
name=
identifier=
target=
demo=
source "${cosysesPath}/prepare-parameters.sh"

if [[ -z "${name}" ]]; then
  name="tauri-app"
fi
if [[ ! "${name}" =~ ^[a-z][a-z0-9-]+$ ]]; then
  >&2 echo "Invalid name: ${name}, use lower case letters, digits and -"
  exit 1
fi

if [[ -z "${identifier}" ]]; then
  identifier="com.example.${name}"
fi
if [[ ! "${identifier}" =~ ^[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)+$ ]]; then
  >&2 echo "Invalid identifier: ${identifier}, use letters, digits and - with dots between them, e.g. com.example.my-app"
  exit 1
fi

if [[ -z "${target}" ]]; then
  target="deb"
fi
if [[ ! "${target}" =~ ^(deb|rpm|package|-)$ ]]; then
  >&2 echo "Invalid target: ${target}, use deb, rpm, package or -"
  exit 1
fi

# There is no service, the port is only needed by the shared script
# shellcheck disable=SC2034
{
  frameworkName="tauri"
  frameworkPort="0"
}
source "${cosysesPath}/Cosyses/framework.sh"

# Vite 8 needs Node.js 22.12
requireNode 22.12

rustVersion=$(rustc --version 2>/dev/null | cut -d ' ' -f 2 || true)
if [[ -z "${rustVersion}" ]] || [[ "$(printf '%s\n' "${tauriRustVersion}" "${rustVersion}" | sort -V | head -n 1)" != "${tauriRustVersion}" ]]; then
  >&2 echo "Tauri ${tauriVersion} needs Rust ${tauriRustVersion} or newer, install it first (e.g. cosyses Rust 1.100)"
  exit 1
fi

for package in build-essential pkg-config file libssl-dev libwebkit2gtk-4.1-dev librsvg2-dev; do
  install-package "${package}"
done

createCommand="npx --yes create-tauri-app@${tauriCreateVersion} ${name} --template vanilla-ts --manager npm --identifier ${identifier} --yes < /dev/null"
if [[ "${name}" != "project" ]]; then
  createCommand+=" && mv ${name} project"
fi
createCommand+=" && cd project"
# The library for Rust and the one for JavaScript have to be of the same version
createCommand+=" && npm pkg set dependencies.@tauri-apps/api=~${tauriVersion}.0 devDependencies.@tauri-apps/cli=~${tauriVersion}.0"
createCommand+=" && cargo add --quiet --manifest-path src-tauri/Cargo.toml tauri@~${tauriVersion}"
if [[ "${demo}" == "yes" ]]; then
  # The demo opens no links, so it does not need the plugin of the template for them
  createCommand+=" && npm pkg delete dependencies.@tauri-apps/plugin-opener"
  createCommand+=" && cargo remove --quiet --manifest-path src-tauri/Cargo.toml tauri-plugin-opener"
  createCommand+=" && rm -r src/assets"
  createCommand+=" && cp $(printf '%q' "${cosysesPath}/Node.js/demo/browser/style.css") src/styles.css"
  createCommand+=" && cp -r $(printf '%q' "${cosysesPath}/Tauri/demo")/. ."
  createCommand+=" && jq -f $(printf '%q' "${cosysesPath}/Tauri/demo-settings.jq") src-tauri/tauri.conf.json > tauri.conf.json"
  createCommand+=" && mv tauri.conf.json src-tauri/tauri.conf.json"
elif [[ -n "${tauriPluginOpenerVersion}" ]]; then
  createCommand+=" && npm pkg set dependencies.@tauri-apps/plugin-opener=~${tauriPluginOpenerVersion}"
  createCommand+=" && cargo add --quiet --manifest-path src-tauri/Cargo.toml tauri-plugin-opener@~${tauriPluginOpenerVersion}"
  tauriCrates+=( tauri-plugin@2.0.3 )
fi
if [[ -n "${tauriRustEdition}" ]]; then
  createCommand+=" && sed -i -E 's/^edition = .*/edition = \"${tauriRustEdition}\"/' src-tauri/Cargo.toml"
fi
if [[ "${#tauriCrates[@]}" -gt 0 ]]; then
  # They only fit together, so they can not be changed one after the other: as dependencies of the project they are
  # selected at once, and stay in Cargo.lock when they are removed from Cargo.toml again
  createCommand+=" && cargo add --quiet --manifest-path src-tauri/Cargo.toml ${tauriCrates[*]/@/@=}"
fi
createCommand+=" && npm install --package-lock-only && cargo generate-lockfile --quiet --manifest-path src-tauri/Cargo.toml"
if [[ "${#tauriCrates[@]}" -gt 0 ]]; then
  createCommand+=" && cargo remove --quiet --manifest-path src-tauri/Cargo.toml ${tauriCrates[*]%@*}"
fi

cosyses \
  --applicationName Cosyses \
  --applicationScript create-project.sh \
  --appPath "${appPath}" \
  --projectFile package.json \
  --createCommand "${createCommand}" \
  --user "${user}"

warnAboutOutdated

# Tauri only accepts true and false for CI, other tools also set it to 1
case "${target}" in
  -)
    exit 0
    ;;
  package)
    echo "Building program"
    runInApp env CI=true npx --no-install tauri build --no-bundle
    echo "Built in: ${appPath}/src-tauri/target/release"
    ;;
  *)
    echo "Building package: ${target}"
    runInApp env CI=true npx --no-install tauri build --bundles "${target}"
    echo "Built in: ${appPath}/src-tauri/target/release/bundle/${target}"
    find "${appPath}/src-tauri/target/release/bundle/${target}" -type f -name "*.${target}"
    ;;
esac
