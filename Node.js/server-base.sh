#!/bin/bash -e

# Creates and runs an application of a small web framework for Node.js, whose TypeScript Node.js runs without a build
# step. Sourced by the version specific install.sh of a framework (e.g. Express/5.3/Ubuntu/install.sh), which sets before:
#   serverTitle        name of the framework, e.g. Express
#   serverNodeVersion  oldest version of Node.js it runs with
#   serverPackages     packages with their version, as arguments of npm pkg set
#   serverPath         directory with the files for new projects (project) and the demo application (demo)
#   frameworkName      default name of the service, the database and its user, e.g. express
# and optionally:
#   serverDemoPackages  further packages of the demo application, as arguments of npm pkg set

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Creates a project with ${serverTitle} (TypeScript, run by Node.js without a build step) in a directory, or takes over the
project the directory already has. Installs its packages, writes its settings to .env and runs it as a service: npm start
in production (after npm run build, if the project has that script), npm run dev in development. Node.js has to be
installed (cosyses Node.js 24.13).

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

if [[ -z "${serverTitle}" ]] || [[ -z "${serverNodeVersion}" ]] || [[ -z "${serverPackages}" ]] || [[ -z "${serverPath}" ]] || [[ -z "${frameworkName}" ]]; then
  >&2 echo "No title, Node.js version, packages, path and name specified!"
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

requireNode "${serverNodeVersion}"

createCommand="cp -r $(printf '%q' "${cosysesPath}/Node.js/server/project") project"
createCommand+=" && cp -r $(printf '%q' "${serverPath}/project")/. project/"
if [[ "${demo}" == "yes" ]]; then
  createCommand+=" && cp $(printf '%q' "${cosysesPath}/Node.js/demo/server")/*.ts $(printf '%q' "${cosysesPath}/Node.js/demo/html")/*.ts project/src/"
  createCommand+=" && cp -r $(printf '%q' "${serverPath}/demo")/. project/"
fi
createCommand+=" && cd project && npm pkg set name=${frameworkName}-app ${serverPackages}"
if [[ "${demo}" == "yes" ]]; then
  createCommand+=" 'dependencies.pg=^8.23.0' 'devDependencies[@types/pg]=^8.23.0' ${serverDemoPackages}"
fi

cosyses \
  --applicationName Cosyses \
  --applicationScript create-project.sh \
  --appPath "${appPath}" \
  --projectFile package.json \
  --createCommand "${createCommand}" \
  --user "${user}"

createEnvFile
setEnvValue PORT "${port}"
if [[ -n "${databaseHost}" ]]; then
  setEnvValue DATABASE_URL "$(databaseUrl)"
fi

waitForDatabase

if [[ "${mode}" == "production" ]]; then
  runInApp npm run --if-present build
  serviceCommand="export NODE_ENV=production; exec npm start"
else
  serviceCommand="exec npm run dev"
fi

createService "${serviceCommand}" \
  --environmentFile "${envFile}" \
  --description "${serviceName} (${serverTitle})" \
  --writtenBy "cosyses ${serverTitle}"
