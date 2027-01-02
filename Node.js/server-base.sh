#!/bin/bash -e

# Creates and runs an application of a small web framework for Node.js or Bun, which run its TypeScript without a build
# step. Sourced by the version specific install.sh of a framework (e.g. Express/5.3/Ubuntu/install.sh), which sets before:
#   serverTitle        name of the framework, e.g. Express
#   serverNodeVersion  oldest version of Node.js it runs with, or for a framework that runs with Bun
#   serverBunVersion   oldest version of Bun
#   serverPackages     packages with their version, as arguments of npm pkg set
#   serverPath         directory with the files for new projects (project) and the demo application (demo)
#   frameworkName      default name of the service, the database and its user, e.g. express
# and optionally:
#   serverDemoPackages  further packages of the demo application, as arguments of npm pkg set
#   serverDemoChanges   directory with the files of the demo application another version of the framework needs

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

if [[ -n "${serverBunVersion}" ]]; then
  serverRuntime="Bun"
  serverRuntimeInstall="cosyses Bun 1.5"
  serverRun="bun run"
  serverPackageSet="bun pm pkg set"
  # Bun takes over the versions of a package-lock.json, if there is no bun.lock
  serverInstall="if [[ -f bun.lock ]]; then bun install --frozen-lockfile; else bun install; fi"
else
  serverRuntime="Node.js"
  serverRuntimeInstall="cosyses Node.js 24.13"
  serverRun="npm run"
  serverPackageSet="npm pkg set"
  # The default of create-project.sh
  serverInstall=
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Creates a project with ${serverTitle} (TypeScript, run by ${serverRuntime} without a build step) in a directory, or takes over the
project the directory already has. Installs its packages, writes its settings to .env and runs it as a service:
${serverRun} start in production (after ${serverRun} build, if the project has that script), ${serverRun} dev in development.
${serverRuntime} has to be installed (${serverRuntimeInstall}).

The variables in .env are exported to the application (the file is read by bash): PORT and with a database host
DATABASE_URL (postgresql://user:password@host:port/name).

OPTIONS:
  --help              Show this message
  --appPath           Directory of the project
  --user              System user who owns the project and runs it, default: the owner of the directory, www-data if it
                      is root or the directory does not exist
  --mode              production or development (restarts after changes), default: production
  --hostName          Host name of the application, not used by ${serverTitle}
  --port              HTTP port, default: 3000
  --databaseHost      PostgreSQL host, default: none
  --databasePort      PostgreSQL port, default: 5432
  --databaseName      Database name, default: ${frameworkName}
  --databaseUser      Database user, default: ${frameworkName}
  --databasePassword  Database password
  --demo              Create a new project with a demo start page and a form, which keeps its entries in the database, or
                      in SQLite (app.db) without one (yes/no), default: no
  --serviceName       Name of the service, default: ${frameworkName}, "-" for no service
  --start             Start (or restart) the service now (yes/no), default: yes

Example: ${scriptFileName} --appPath /var/www/${frameworkName} --port 3000
EOF
}

if [[ -z "${cosysesPath}" ]]; then
  >&2 echo "No cosyses path exported!"
  echo ""
  exit 1
fi

if [[ -z "${serverTitle}" ]] || [[ -z "${serverNodeVersion}${serverBunVersion}" ]] || [[ -z "${serverPackages}" ]] || [[ -z "${serverPath}" ]] || [[ -z "${frameworkName}" ]]; then
  >&2 echo "No title, version of Node.js or Bun, packages, path and name specified!"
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

frameworkPort="3000"
source "${cosysesPath}/Cosyses/framework.sh"

if [[ -n "${serverBunVersion}" ]]; then
  requireBun "${serverBunVersion}"
else
  requireNode "${serverNodeVersion}"
fi

createCommand="cp -r $(printf '%q' "${cosysesPath}/Node.js/server/project") project"
createCommand+=" && cp -r $(printf '%q' "${serverPath}/project")/. project/"
if [[ "${demo}" == "yes" ]]; then
  createCommand+=" && cp $(printf '%q' "${cosysesPath}/Node.js/demo/server")/*.ts $(printf '%q' "${cosysesPath}/Node.js/demo/html")/*.ts project/src/"
  createCommand+=" && cp -r $(printf '%q' "${serverPath}/demo")/. project/"
  if [[ -n "${serverDemoChanges}" ]]; then
    createCommand+=" && cp -r $(printf '%q' "${serverDemoChanges}")/. project/"
  fi
fi
createCommand+=" && cd project && ${serverPackageSet} name=${frameworkName}-app ${serverPackages}"
if [[ "${demo}" == "yes" ]]; then
  createCommand+=" 'dependencies.pg=^8.23.0' 'devDependencies[@types/pg]=^8.23.0' ${serverDemoPackages}"
fi

cosyses \
  --applicationName Cosyses \
  --applicationScript create-project.sh \
  --appPath "${appPath}" \
  --projectFile package.json \
  --createCommand "${createCommand}" \
  --installCommand "${serverInstall}" \
  --user "${user}"

createEnvFile
setEnvValue PORT "${port}"
if [[ -n "${databaseHost}" ]]; then
  setEnvValue DATABASE_URL "$(databaseUrl)"
fi

waitForDatabase

if [[ "${mode}" == "production" ]]; then
  if [[ -n "${serverBunVersion}" ]]; then
    runInApp bun run --if-present build
  else
    runInApp npm run --if-present build
  fi
  serviceCommand="export NODE_ENV=production; exec ${serverRun} start"
else
  serviceCommand="exec ${serverRun} dev"
fi

createService "${serviceCommand}" \
  --environmentFile "${envFile}" \
  --description "${serviceName} (${serverTitle})" \
  --writtenBy "cosyses ${serverTitle}"
