#!/bin/bash -e

# Creates and runs an application of a framework that renders its pages on a Node.js server and is built with Vite.
# Sourced by the version specific install.sh of a framework (e.g. SvelteKit/3.7/Ubuntu/install.sh), which sets before:
#   ssrTitle               name of the framework, e.g. SvelteKit
#   ssrNodeVersion         oldest version of Node.js it runs with
#   ssrCreateCommand       creates the project in the directory project
#   ssrPackages            packages with their version, as arguments of npm pkg set
#   ssrDemoPath            directory with the demo application
#   ssrDemoServerPath      directory in the project for the shared files that only run on the server
#   ssrDemoStyleFile       path in the project for the shared style sheet
#   ssrServerFile          file the build writes, which the production mode needs
#   ssrProductionCommand   command of the production server, reads HOST and PORT
#   ssrDevelopmentCommand  command of the development server
#   frameworkName          default name of the service, the database and its user, e.g. sveltekit
#   frameworkPort          default HTTP port
# and optionally:
#   ssrProjectPath         directory with files for every new project, e.g. its configuration
#   ssrDemoRemove          files of a new project the demo replaces, separated by spaces

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Creates a ${ssrTitle} project (TypeScript, server-side rendering with Node.js) in a directory, or takes over the project
the directory already has. Installs its packages, writes its settings to .env, builds it and runs it as a service.
Node.js has to be installed (cosyses Node.js 24.13). The production mode of an existing project needs its build to write
a server for Node.js (${ssrServerFile}).

The variables in .env are exported to the application (the file is read by bash): HOST, PORT, ORIGIN and with a database
host DATABASE_URL (postgresql://user:password@host:port/name).

OPTIONS:
  --help              Show this message
  --appPath           Directory of the project
  --user              System user who owns the project and runs it, default: the owner of the directory, www-data if it
                      is root or the directory does not exist
  --mode              production (builds the project and runs its server) or development (development server, reloads
                      changed files), default: production
  --hostName          Host name of the application, allowed for the development server, several separated by comma,
                      default: localhost
  --port              HTTP port, default: ${frameworkPort}
  --origin            Address of the application in the browser, forms sent by other sites are refused. Needed if a
                      server in front of the application offers it with HTTPS or another port, e.g.
                      https://www.example.com, default: http:// and the first host name (with the port for localhost)
  --databaseHost      PostgreSQL host, default: none
  --databasePort      PostgreSQL port, default: 5432
  --databaseName      Database name, default: ${frameworkName}
  --databaseUser      Database user, default: ${frameworkName}
  --databasePassword  Database password
  --demo              Create a new project with a demo start page and a form, which keeps its entries in the database, or
                      in SQLite (app.db) without one (yes/no), default: no
  --serviceName       Name of the service, default: ${frameworkName}, "-" for no service
  --start             Start (or restart) the service now (yes/no), default: yes

Example: ${scriptFileName} --appPath /var/www/${frameworkName} --hostName www.example.com --origin https://www.example.com
EOF
}

if [[ -z "${cosysesPath}" ]]; then
  >&2 echo "No cosyses path exported!"
  echo ""
  exit 1
fi

for ssrSetting in ssrTitle ssrNodeVersion ssrCreateCommand ssrPackages ssrDemoPath ssrDemoServerPath ssrDemoStyleFile ssrServerFile ssrProductionCommand ssrDevelopmentCommand; do
  if [[ -z "${!ssrSetting}" ]]; then
    >&2 echo "No ${ssrSetting} specified!"
    echo ""
    exit 1
  fi
done

appPath=
user=
mode=
hostName=
port=
origin=
databaseHost=
databasePort=
databaseName=
databaseUser=
databasePassword=
demo=
serviceName=
start=
source "${cosysesPath}/prepare-parameters.sh"

source "${cosysesPath}/Cosyses/framework.sh"

if [[ -z "${origin}" ]]; then
  origin="http://${hostName%%,*}"
  if [[ "${origin}" == "http://localhost" ]]; then
    origin+=":${port}"
  fi
fi

requireNode "${ssrNodeVersion}"

createCommand="${ssrCreateCommand}"
createCommand+=" && printf '\n.env\napp.db\n' >> project/.gitignore"
if [[ -n "${ssrProjectPath}" ]]; then
  createCommand+=" && cp -r $(printf '%q' "${ssrProjectPath}")/. project/"
fi
if [[ "${demo}" == "yes" ]]; then
  if [[ -n "${ssrDemoRemove}" ]]; then
    createCommand+=" && (cd project && rm -r ${ssrDemoRemove})"
  fi
  createCommand+=" && mkdir -p project/${ssrDemoServerPath}"
  createCommand+=" && cp $(printf '%q' "${cosysesPath}/Node.js/demo/server/notes.ts") project/${ssrDemoServerPath}/"
  createCommand+=" && cp -r $(printf '%q' "${ssrDemoPath}")/. project/"
  createCommand+=" && cp $(printf '%q' "${cosysesPath}/Node.js/demo/browser/style.css") project/${ssrDemoStyleFile}"
fi
createCommand+=" && cd project && npm pkg set name=${frameworkName} ${ssrPackages}"
if [[ "${demo}" == "yes" ]]; then
  createCommand+=" 'dependencies.pg=^8.23.0' 'devDependencies[@types/pg]=^8.23.0'"
fi

cosyses \
  --applicationName Cosyses \
  --applicationScript create-project.sh \
  --appPath "${appPath}" \
  --projectFile package.json \
  --createCommand "${createCommand}" \
  --user "${user}"

createEnvFile
setEnvValue HOST "0.0.0.0"
setEnvValue PORT "${port}"
setEnvValue ORIGIN "${origin}"
# Read by Vite in addition to server.allowedHosts of the project
setEnvValue __VITE_ADDITIONAL_SERVER_ALLOWED_HOSTS "${hostName}"
if [[ -n "${databaseHost}" ]]; then
  setEnvValue DATABASE_URL "$(databaseUrl)"
fi

waitForDatabase

if [[ "${mode}" == "production" ]]; then
  echo "Building project"
  # With the variables, because the configuration of some frameworks reads ORIGIN
  runWithEnv "npm run build"
  if [[ ! -f "${appPath}/${ssrServerFile}" ]]; then
    >&2 echo "The build did not write a server for Node.js: ${ssrServerFile}"
    exit 1
  fi
  serviceCommand="export NODE_ENV=production; exec ${ssrProductionCommand}"
else
  serviceCommand="exec ${ssrDevelopmentCommand}"
fi

createService "${serviceCommand}" \
  --environmentFile "${envFile}" \
  --description "${serviceName} (${ssrTitle})" \
  --writtenBy "cosyses ${ssrTitle}"
