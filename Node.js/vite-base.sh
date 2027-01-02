#!/bin/bash -e

# Creates and runs a browser application built with Vite. Sourced by the version specific install.sh of a framework (e.g.
# React/19.3/Ubuntu/install.sh), which sets before:
#   viteTitle       name of the framework, e.g. React
#   viteTemplate    template of create-vite, e.g. react-ts
#   viteDemoPath    directory with the demo application
#   viteStyleFile   global style sheet of the template, e.g. src/index.css
#   vitePackages    packages with their version, as arguments of npm pkg set
#   frameworkName   default name of the service, e.g. react
# and optionally:
#   viteProjectPath  directory with files for every new project, if create-vite has no template for the framework
#   viteRemove       files of the template a new project does not need, separated by spaces
#   viteCreateVersion  version of create-vite, if the newest template does not accept the version of the framework,
#                      default: 9
#   viteHostsConfig    "yes" if the Vite of the template does not read the variable with the host names, a new project
#                      passes it on in vite.config.ts then
#   viteCommand        command that changes the files of a new project at the end, runs in its directory

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Creates a ${viteTitle} project (TypeScript, Vite) in a directory, or takes over the Vite project the directory already
has. Installs its packages, builds it and runs it as a service. Node.js has to be installed (cosyses Node.js 24.13), for
the production mode also sirv, which serves the built files (cosyses Sirv 3.0).

The application runs in the browser and has no server of its own, so the options for a database other frameworks have
(--databaseHost, ...) are accepted, but not used.

OPTIONS:
  --help         Show this message
  --appPath      Directory of the project
  --user         System user who owns the project and runs it, default: the owner of the directory, www-data if it is
                 root or the directory does not exist
  --mode         production (builds the project and serves the files in dist) or development (development server of
                 Vite, reloads changed files), default: production
  --hostName     Host name of the application, allowed for the development server, several separated by comma, default:
                 localhost
  --port         HTTP port, default: 5173
  --demo         Create a new project with a demo start page and a form, which keeps its entries in the browser
                 (yes/no), default: no
  --serviceName  Name of the service, default: ${frameworkName}, "-" for no service
  --start        Start (or restart) the service now (yes/no), default: yes

Example: ${scriptFileName} --appPath /var/www/${frameworkName} --hostName www.example.com
EOF
}

if [[ -z "${cosysesPath}" ]]; then
  >&2 echo "No cosyses path exported!"
  echo ""
  exit 1
fi

if [[ -z "${viteTitle}" ]] || [[ -z "${viteTemplate}" ]] || [[ -z "${viteDemoPath}" ]] || [[ -z "${viteStyleFile}" ]] || [[ -z "${vitePackages}" ]]; then
  >&2 echo "No title, template, demo path, style file and packages specified!"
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

frameworkPort="5173"
source "${cosysesPath}/Cosyses/framework.sh"

# Vite 8 needs Node.js 22.12
requireNode 22.12
if [[ "${mode}" == "production" ]]; then
  requireSirv
fi

createCommand="npx --yes create-vite@${viteCreateVersion:-9} project --template ${viteTemplate} --no-interactive"
createCommand+=" && printf '\n.env\n' >> project/.gitignore"
if [[ -n "${viteRemove}" ]]; then
  createCommand+=" && (cd project && rm -r ${viteRemove})"
fi
if [[ -n "${viteProjectPath}" ]]; then
  createCommand+=" && cp -r $(printf '%q' "${viteProjectPath}")/. project/"
fi
if [[ "${demo}" == "yes" ]]; then
  createCommand+=" && cp $(printf '%q' "${cosysesPath}/Node.js/demo/browser/notes.ts") project/src/"
  createCommand+=" && cp $(printf '%q' "${cosysesPath}/Node.js/demo/browser/style.css") project/${viteStyleFile}"
  createCommand+=" && cp -r $(printf '%q' "${viteDemoPath}")/. project/"
fi
if [[ "${viteHostsConfig}" == "yes" ]]; then
  createCommand+=" && bash $(printf '%q' "${cosysesPath}/Node.js/vite/allowed-hosts.sh") project/vite.config.ts"
fi
if [[ -n "${viteCommand}" ]]; then
  createCommand+=" && (cd project && ${viteCommand})"
fi
createCommand+=" && cd project && npm pkg set name=${frameworkName} ${vitePackages}"

cosyses \
  --applicationName Cosyses \
  --applicationScript create-project.sh \
  --appPath "${appPath}" \
  --projectFile package.json \
  --createCommand "${createCommand}" \
  --user "${user}"

createEnvFile
# Read by Vite in addition to server.allowedHosts of the project
setEnvValue __VITE_ADDITIONAL_SERVER_ALLOWED_HOSTS "${hostName}"

if [[ "${mode}" == "production" ]]; then
  echo "Building project"
  runInApp npm run build
  serviceCommand="exec sirv dist --single --etag --host 0.0.0.0 --port ${port}"
else
  serviceCommand="exec node_modules/.bin/vite --host 0.0.0.0 --port ${port} --strictPort"
fi

createService "${serviceCommand}" \
  --environmentFile "${envFile}" \
  --description "${serviceName} (${viteTitle})" \
  --writtenBy "cosyses ${viteTitle}"
