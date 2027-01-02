#!/bin/bash -e

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Creates a NestJS project (TypeScript, without the observability service of NestJS) in a directory, or takes over the
project the directory already has. Installs its packages, writes its settings to .env, builds it and runs it as a
service. Node.js has to be installed (cosyses Node.js 26.13).

The variables in .env are exported to the application (the file is read by bash): PORT and with a database host
DATABASE_URL (postgresql://user:password@host:port/name).

OPTIONS:
  --help              Show this message
  --appPath           Directory of the project
  --user              System user who owns the project and runs it, default: the owner of the directory, www-data if it
                      is root or the directory does not exist
  --mode              production (npm run build and start:prod) or development (npm run start:dev, reloads changed
                      files), default: production
  --hostName          Host name of the application, not used by NestJS
  --port              HTTP port, default: 3000
  --databaseHost      PostgreSQL host, default: none
  --databasePort      PostgreSQL port, default: 5432
  --databaseName      Database name, default: nestjs
  --databaseUser      Database user, default: nestjs
  --databasePassword  Database password
  --demo              Create a new project with a demo start page and a form, which keeps its entries in the database, or
                      in SQLite (app.db) without one (yes/no), default: no
  --serviceName       Name of the service, default: nestjs, "-" for no service
  --start             Start (or restart) the service now (yes/no), default: yes

Example: ${scriptFileName} --appPath /var/www/nestjs --port 3000
EOF
}

if [[ -z "${cosysesPath}" ]]; then
  >&2 echo "No cosyses path exported!"
  echo ""
  exit 1
fi

# Set by the version specific install.sh which sources this script
if [[ -z "${nestVersion}" ]] || [[ -z "${nestCliVersion}" ]] || [[ -z "${nestNodeVersion}" ]]; then
  >&2 echo "No NestJS, NestJS CLI and Node.js version specified!"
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

frameworkName="nestjs"
frameworkPort="3000"
source "${cosysesPath}/Cosyses/framework.sh"

requireNode "${nestNodeVersion}"

createCommand="npx --yes '@nestjs/cli@~${nestCliVersion}.0' new project --package-manager npm --skip-git --skip-install"
# NestJS 10 has no such options and creates projects with CommonJS modules, for which the demo needs other imports
if [[ "${nestVersion%%.*}" -ge 12 ]]; then
  createCommand+=" --skip-skills --no-observe --no-interactive"
  demoPath="${cosysesPath}/NestJS/demo"
else
  createCommand+=" < /dev/null"
  demoPath="${cosysesPath}/NestJS/demo-10"
fi
createCommand+=" && cp $(printf '%q' "${cosysesPath}/NestJS/project/.gitignore") project/"
if [[ "${demo}" == "yes" ]]; then
  createCommand+=" && cp $(printf '%q' "${cosysesPath}/Node.js/demo/server")/*.ts $(printf '%q' "${cosysesPath}/Node.js/demo/html")/*.ts project/src/"
  createCommand+=" && cp -r $(printf '%q' "${demoPath}")/. project/"
fi
createCommand+=" && cd project && npm pkg set name=${frameworkName}"
for package in common core platform-express; do
  createCommand+=" 'dependencies[@nestjs/${package}]=~${nestVersion}.0'"
done
createCommand+=" 'devDependencies[@nestjs/testing]=~${nestVersion}.0'"
if [[ "${demo}" == "yes" ]]; then
  createCommand+=" 'dependencies.pg=^8.23.0' 'devDependencies[@types/pg]=^8.23.0'"
  if [[ "${nestVersion%%.*}" -lt 12 ]]; then
    # The older types of the generator do not know the SQLite module of Node.js
    createCommand+=" 'devDependencies[@types/node]=^22.13.0'"
  fi
  if [[ -n "${nestTypeScriptVersion}" ]]; then
    createCommand+=" 'devDependencies.typescript=~${nestTypeScriptVersion}.0'"
  fi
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
  echo "Building project"
  runInApp npm run build
  serviceCommand="export NODE_ENV=production; exec npm run start:prod"
else
  serviceCommand="exec npm run start:dev"
fi

createService "${serviceCommand}" \
  --environmentFile "${envFile}" \
  --description "${serviceName} (NestJS)" \
  --writtenBy "cosyses NestJS"
