#!/bin/bash -e

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Creates a Next.js project (TypeScript, App Router, ESLint) in a directory, or takes over the project the directory
already has. Installs its packages, writes its settings to .env, builds it and runs it as a service. Node.js has to be
installed (cosyses Node.js 24.13).

With a database host, .env gets the variable DATABASE_URL (postgresql://user:password@host:port/name). The demo
application reads it, other projects need a database package of their choice.

OPTIONS:
  --help              Show this message
  --appPath           Directory of the project
  --user              System user who owns the project and runs it, default: the owner of the directory, www-data if it
                      is root or the directory does not exist
  --mode              production (build and next start) or development (next dev, reloads changed files),
                      default: production
  --hostName          Host name of the application, allowed to load the resources of the development server,
                      default: localhost
  --port              HTTP port, default: 3000
  --databaseHost      PostgreSQL host, default: none
  --databasePort      PostgreSQL port, default: 5432
  --databaseName      Database name, default: nextjs
  --databaseUser      Database user, default: nextjs
  --databasePassword  Database password
  --demo              Create a new project with a demo start page and a form, which keeps its entries in the database, or
                      in memory without one (yes/no), default: no
  --serviceName       Name of the service, default: nextjs, "-" for no service
  --start             Start (or restart) the service now (yes/no), default: yes

Example: ${scriptFileName} --appPath /var/www/nextjs --hostName www.example.com
EOF
}

if [[ -z "${cosysesPath}" ]]; then
  >&2 echo "No cosyses path exported!"
  echo ""
  exit 1
fi

# Set by the version specific install.sh which sources this script
if [[ -z "${nextVersion}" ]] || [[ -z "${nextNodeVersion}" ]]; then
  >&2 echo "No Next.js and Node.js version specified!"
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

frameworkName="nextjs"
frameworkPort="3000"
source "${cosysesPath}/Cosyses/framework.sh"

nodeVersion=$(node --version 2>/dev/null || true)
if [[ -z "${nodeVersion}" ]] || [[ "$(printf '%s\n' "${nextNodeVersion}" "${nodeVersion#v}" | sort -V | head -n 1)" != "${nextNodeVersion}" ]]; then
  >&2 echo "Next.js ${nextVersion} needs Node.js ${nextNodeVersion} or newer, install it first (e.g. cosyses Node.js 24.13)"
  exit 1
fi

createCommand="export NEXT_TELEMETRY_DISABLED=1"
createCommand+=" && npx --yes 'create-next-app@~${nextVersion}.0' project --yes --ts --app --no-src-dir --no-tailwind --eslint --use-npm --disable-git --skip-install"
createCommand+=" && cp $(printf '%q' "${cosysesPath}/Next.js/project/next.config.ts") project/"
createCommand+=" && cd project && npm pkg set name=${frameworkName}"
if [[ "${demo}" == "yes" ]]; then
  createCommand+=" && npm pkg set 'dependencies.pg=^8.23.0' 'devDependencies[@types/pg]=^8'"
  createCommand+=" && cp -r $(printf '%q' "${cosysesPath}/Next.js/demo")/. ."
fi

cosyses \
  --applicationName Cosyses \
  --applicationScript create-project.sh \
  --appPath "${appPath}" \
  --projectFile package.json \
  --createCommand "${createCommand}" \
  --user "${user}"

createEnvFile
setEnvValue ALLOWED_DEV_ORIGINS "${hostName}"
if [[ -n "${databaseHost}" ]]; then
  setEnvValue DATABASE_URL "$(databaseUrl)"
fi

waitForDatabase

if [[ "${mode}" == "production" ]]; then
  echo "Building project"
  runInApp env NEXT_TELEMETRY_DISABLED=1 npm run build
  serviceCommand="next start"
else
  serviceCommand="next dev"
fi

createService "NEXT_TELEMETRY_DISABLED=1 exec node_modules/.bin/${serviceCommand} --hostname 0.0.0.0 --port ${port}" \
  --description "${serviceName} (Next.js)" \
  --writtenBy "cosyses Next.js"
