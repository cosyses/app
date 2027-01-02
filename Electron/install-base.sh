#!/bin/bash -e

# Creates an Electron project and builds its package. Sourced by the version specific install.sh, which sets before:
#   electronVersion       e.g. 45.8
#   electronForgeVersion  version of Electron Forge that creates a new project, e.g. 8.1

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Creates an Electron project (TypeScript, Vite, Electron Forge) in a directory, or takes over the project with Electron
Forge the directory already has. Installs its packages and builds the application for Linux, the result is in the
directory out of the project. Node.js has to be installed (cosyses Node.js 26.13).

It is a desktop application, so no service is created. Packages for Windows and macOS have to be built on these systems.

OPTIONS:
  --help     Show this message
  --appPath  Directory of the project
  --user     System user who owns the project and builds it, default: the owner of the directory, www-data if it is root
             or the directory does not exist
  --name     Name of a new project, its program and its package (lower case letters, digits and -), default:
             electron-app
  --target   What to build: deb (package for Debian and Ubuntu), zip, package (only the directory with the program) or -
             for nothing, default: deb
  --demo     Create a new project with a demo window and a form, which keeps its entries in a file of the user
             (yes/no), default: no

Example: ${scriptFileName} --appPath /var/www/electron --name my-app
EOF
}

if [[ -z "${cosysesPath}" ]]; then
  >&2 echo "No cosyses path exported!"
  echo ""
  exit 1
fi

if [[ -z "${electronVersion}" ]] || [[ -z "${electronForgeVersion}" ]]; then
  >&2 echo "No version of Electron and Electron Forge specified!"
  echo ""
  exit 1
fi

appPath=
user=
name=
target=
demo=
source "${cosysesPath}/prepare-parameters.sh"

if [[ -z "${name}" ]]; then
  name="electron-app"
fi
if [[ ! "${name}" =~ ^[a-z][a-z0-9-]+$ ]]; then
  >&2 echo "Invalid name: ${name}, use lower case letters, digits and -"
  exit 1
fi

if [[ -z "${target}" ]]; then
  target="deb"
fi

# Electron Forge itself needs git
packages=(git)
case "${target}" in
  deb)
    packages+=(dpkg fakeroot)
    ;;
  zip)
    packages+=(zip)
    ;;
  package | -) ;;
  *)
    >&2 echo "Invalid target: ${target}, use deb, zip, package or -"
    exit 1
    ;;
esac

# There is no service, the port is only needed by the shared script
# shellcheck disable=SC2034
{
  frameworkName="electron"
  frameworkPort="0"
}
source "${cosysesPath}/Cosyses/framework.sh"

# Electron Forge 8 needs Node.js 22.12
requireNode 22.12

for package in "${packages[@]}"; do
  install-package "${package}"
done

createCommand="npx --yes create-electron-app@${electronForgeVersion} project --template vite --typescript < /dev/null"
createCommand+=" && cd project && rm -rf .git"
createCommand+=" && npm pkg set name=${name} productName=${name}"
createCommand+=" && npm install --save-dev electron@~${electronVersion}.0"
if [[ "${demo}" == "yes" ]]; then
  createCommand+=" && cp $(printf '%q' "${cosysesPath}/Node.js/demo/browser/style.css") src/index.css"
  createCommand+=" && cp -r $(printf '%q' "${cosysesPath}/Electron/demo")/. ."
  # The shared style sheet in the format of the project
  createCommand+=" && npx --no-install oxfmt --write src/index.css"
fi
# Installed again in the directory of the project
createCommand+=" && rm -r node_modules"

cosyses \
  --applicationName Cosyses \
  --applicationScript create-project.sh \
  --appPath "${appPath}" \
  --projectFile package.json \
  --createCommand "${createCommand}" \
  --user "${user}"

warnAboutOutdated

case "${target}" in
  -)
    exit 0
    ;;
  package)
    echo "Building program"
    runInApp npx --no-install electron-forge package
    ;;
  *)
    echo "Building package: ${target}"
    runInApp npx --no-install electron-forge make --targets "@electron-forge/maker-${target}"
    ;;
esac

echo "Built in: ${appPath}/out"
if [[ "${target}" == "package" ]]; then
  find "${appPath}/out" -mindepth 1 -maxdepth 1 -type d ! -name make
else
  find "${appPath}/out/make" -type f -name "*.${target}"
fi
