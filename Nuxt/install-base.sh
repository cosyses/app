#!/bin/bash -e

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Creates a Nuxt project (Vue.js with server-side rendering, TypeScript) in a directory, or takes over the project the
directory already has. Installs its packages, writes its settings to .env, builds it and runs it as a service. Node.js
has to be installed (cosyses Node.js 26.13).

The variables in .env are exported to the application (the file is read by bash): PORT and with a database host
DATABASE_URL (postgresql://user:password@host:port/name).

OPTIONS:
  --help              Show this message
  --appPath           Directory of the project
  --user              System user who owns the project and runs it, default: the owner of the directory, www-data if it
                      is root or the directory does not exist
  --mode              production (nuxt build and its Node.js server) or development (nuxt dev, reloads changed files),
                      default: production
  --hostName          Host name of the application, allowed for the development server, several separated by comma,
                      default: localhost
  --port              HTTP port, default: 3000
  --databaseHost      PostgreSQL host, default: none
  --databasePort      PostgreSQL port, default: 5432
  --databaseName      Database name, default: nuxt
  --databaseUser      Database user, default: nuxt
  --databasePassword  Database password
  --demo              Create a new project with a demo start page and a form, which keeps its entries in the database, or
                      in SQLite (app.db) without one (yes/no), default: no
  --serviceName       Name of the service, default: nuxt, "-" for no service
  --start             Start (or restart) the service now (yes/no), default: yes

Example: ${scriptFileName} --appPath /var/www/nuxt --hostName www.example.com
EOF
}

if [[ -z "${cosysesPath}" ]]; then
  >&2 echo "No cosyses path exported!"
  echo ""
  exit 1
fi

# Set by the version specific install.sh which sources this script
if [[ -z "${nuxtVersion}" ]] || [[ -z "${nuxtNodeVersion}" ]]; then
  >&2 echo "No Nuxt and Node.js version specified!"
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

frameworkName="nuxt"
frameworkPort="3000"
source "${cosysesPath}/Cosyses/framework.sh"

requireNode "${nuxtNodeVersion}"

export NUXT_TELEMETRY_DISABLED=1

createCommand="npx --yes create-nuxt@latest project --template minimal --packageManager npm --no-gitInit --no-install --no-modules < /dev/null"
createCommand+=" && printf '\napp.db\n' >> project/.gitignore"
# The generator only knows projects of Nuxt 4
if [[ "${nuxtVersion%%.*}" -ge 4 ]]; then
  createCommand+=" && cp $(printf '%q' "${cosysesPath}/Nuxt/project/nuxt.config.ts") project/"
  typePackages="'devDependencies.typescript=~6.0.0' 'devDependencies.vue-tsc=^3.4.3'"
else
  createCommand+=" && cp -r $(printf '%q' "${cosysesPath}/Nuxt/project-3")/. project/"
  typePackages="'devDependencies.typescript=~5.9.0' 'devDependencies.vue-tsc=^2.2.0'"
fi
if [[ "${demo}" == "yes" ]]; then
  createCommand+=" && mkdir -p project/server/utils && cp $(printf '%q' "${cosysesPath}/Node.js/demo/server")/*.ts project/server/utils/"
  createCommand+=" && cp -r $(printf '%q' "${cosysesPath}/Nuxt/demo")/. project/"
  if [[ "${nuxtVersion%%.*}" -lt 4 ]]; then
    createCommand+=" && cp -r $(printf '%q' "${cosysesPath}/Nuxt/demo-3")/. project/"
  fi
  createCommand+=" && cp $(printf '%q' "${cosysesPath}/Node.js/demo/browser/style.css") project/app/"
fi
createCommand+=" && cd project && npm pkg set name=${frameworkName} 'dependencies.nuxt=~${nuxtVersion}.0'"
if [[ "${demo}" == "yes" ]]; then
  createCommand+=" 'dependencies.pg=^8.23.0' 'devDependencies[@types/pg]=^8.23.0' ${typePackages}"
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
# Read by the Vite of the development server and by the nuxt.config.ts of new projects
setEnvValue __VITE_ADDITIONAL_SERVER_ALLOWED_HOSTS "${hostName}"
if [[ -n "${databaseHost}" ]]; then
  setEnvValue DATABASE_URL "$(databaseUrl)"
fi

waitForDatabase

if [[ "${mode}" == "production" ]]; then
  echo "Building project"
  runInApp npm run build
  serviceCommand="export NODE_ENV=production; exec node .output/server/index.mjs"
else
  serviceCommand="exec node_modules/.bin/nuxt dev --host 0.0.0.0 --port ${port}"
fi

createService "export NUXT_TELEMETRY_DISABLED=1; ${serviceCommand}" \
  --environmentFile "${envFile}" \
  --description "${serviceName} (Nuxt)" \
  --writtenBy "cosyses Nuxt"
