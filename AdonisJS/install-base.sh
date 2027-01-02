#!/bin/bash -e

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Creates an AdonisJS project (TypeScript, starter kit with pages rendered on the server) in a directory, or takes over
the project the directory already has. Installs its packages, writes its settings to .env, builds it, runs the migrations
of its database and runs it as a service. Node.js has to be installed (cosyses Node.js 24.13).

The variables in .env are exported to the application (the file is read by bash): NODE_ENV, HOST, PORT, APP_URL, APP_KEY
(created once) and with a database host DATABASE_URL (postgresql://user:password@host:port/name). A new project uses
this database, without one SQLite in the directory tmp. An existing project has to read DATABASE_URL itself.

OPTIONS:
  --help              Show this message
  --appPath           Directory of the project
  --user              System user who owns the project and runs it, default: the owner of the directory, www-data if it
                      is root or the directory does not exist
  --mode              production (builds the project and runs its server) or development (node ace serve, reloads
                      changed files), default: production
  --hostName          Host name of the application, several separated by comma, default: localhost
  --port              HTTP port, default: 3333
  --origin            Address of the application in the browser (APP_URL). Needed if a server in front of the application
                      offers it with HTTPS or another port, e.g. https://www.example.com. A new project only sends its
                      cookies with HTTPS then, default: http:// and the first host name (with the port for localhost)
  --databaseHost      PostgreSQL host, default: none
  --databasePort      PostgreSQL port, default: 5432
  --databaseName      Database name, default: adonisjs
  --databaseUser      Database user, default: adonisjs
  --databasePassword  Database password
  --demo              Create a new project with a demo start page and a form, which keeps its entries in the database
                      (yes/no), default: no
  --serviceName       Name of the service, default: adonisjs, "-" for no service
  --start             Start (or restart) the service now (yes/no), default: yes

Example: ${scriptFileName} --appPath /var/www/adonisjs --hostName www.example.com --origin https://www.example.com
EOF
}

if [[ -z "${cosysesPath}" ]]; then
  >&2 echo "No cosyses path exported!"
  echo ""
  exit 1
fi

# Set by the version specific install.sh which sources this script
if [[ -z "${adonisVersion}" ]] || [[ -z "${adonisNodeVersion}" ]]; then
  >&2 echo "No AdonisJS and Node.js version specified!"
  echo ""
  exit 1
fi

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

frameworkName="adonisjs"
frameworkPort="3333"
source "${cosysesPath}/Cosyses/framework.sh"

if [[ -z "${origin}" ]]; then
  origin="http://${hostName%%,*}"
  if [[ "${origin}" == "http://localhost" ]]; then
    origin+=":${port}"
  fi
fi

requireNode "${adonisNodeVersion}"

# The package for SQLite (better-sqlite3) contains its binaries, but with a package-lock.json npm starts its build
# nevertheless, which then has nothing to compile
install-package make
install-package python3

# AdonisJS 5 is written as CommonJS modules. Its generator asks for the newest versions of packages that do not work with
# it anymore, so the project is an own one. AdonisJS 6 has its own generator and project files
adonisMajor="${adonisVersion%%.*}"
if [[ "${adonisMajor}" -ge 7 ]]; then
  createCommand="npx --yes create-adonisjs@3 project --kit=hypermedia --pkg=npm --skip-migrations < /dev/null"
  prepareScript="prepare-project.sh"
elif [[ "${adonisMajor}" -le 5 ]]; then
  createCommand="cp -r $(printf '%q' "${cosysesPath}/AdonisJS/project-5") project && cp project/.env.example project/.env"
  if [[ "${demo}" == "yes" ]]; then
    createCommand+=" && rm project/resources/views/welcome.edge project/tests/functional/hello_world.spec.ts"
    createCommand+=" && cp -r $(printf '%q' "${cosysesPath}/AdonisJS/demo-5")/. project/"
  fi
else
  createCommand="npx --yes create-adonisjs@2 project --kit=web --db=sqlite --auth-guard=session --pkg=npm < /dev/null"
  prepareScript="prepare-project-6.sh"
fi
if [[ "${adonisMajor}" -gt 5 ]]; then
  createCommand+=" && bash $(printf '%q' "${cosysesPath}/AdonisJS/${prepareScript}") project ${demo}"
fi
createCommand+=" && cd project && npm pkg set name=${frameworkName} 'dependencies[@adonisjs/core]=~${adonisVersion}.0' 'dependencies.pg=^8.23.0'"

cosyses \
  --applicationName Cosyses \
  --applicationScript create-project.sh \
  --appPath "${appPath}" \
  --projectFile package.json \
  --createCommand "${createCommand}" \
  --user "${user}"

createEnvFile
# The project generator writes the file readable for everybody
chmod 0640 "${envFile}"
setEnvValue NODE_ENV "${mode}"
setEnvValue HOST "0.0.0.0"
setEnvValue PORT "${port}"
setEnvValue APP_URL "${origin}"
if ! hasEnvValue APP_KEY; then
  setEnvValue APP_KEY "$(node -p "crypto.randomBytes(24).toString('base64url')")"
fi
# Read by Vite in addition to server.allowedHosts of the project
setEnvValue __VITE_ADDITIONAL_SERVER_ALLOWED_HOSTS "${hostName}"
if [[ -n "${databaseHost}" ]]; then
  setEnvValue DATABASE_URL "$(databaseUrl)"
fi

waitForDatabase

runInApp mkdir -p tmp

if [[ "${mode}" == "production" ]]; then
  # The application keeps its files (e.g. the SQLite database) in tmp of the directory it runs in, and every build
  # empties the directory build
  if [[ -d "${appPath}/build/tmp" ]] && [[ ! -L "${appPath}/build/tmp" ]]; then
    echo "Moving files of the application from build/tmp to tmp"
    runInApp cp -an build/tmp/. tmp/
  fi
  echo "Building project"
  if [[ "${adonisMajor}" -gt 5 ]]; then
    runWithEnv "node ace build"
  else
    runWithEnv "node ace build --production"
  fi
  runInApp ln -sfn ../tmp build/tmp
  # Finds the packages in the directory above
  if [[ "${adonisMajor}" -gt 5 ]]; then
    aceCommand="cd build && node ace.js"
    serviceCommand="cd build; exec node bin/server.js"
  else
    # The settings are in the environment, there is no .env in build
    aceCommand="cd build && ENV_SILENT=true node ace"
    serviceCommand="cd build; export ENV_SILENT=true; exec node server.js"
  fi
else
  aceCommand="node ace"
  if [[ "${adonisMajor}" -gt 5 ]]; then
    serviceCommand="exec node ace serve --hmr --no-clear"
  else
    serviceCommand="exec node ace serve --watch"
  fi
fi

if grep -q '"@adonisjs/lucid"' "${appPath}/package.json" && [[ -d "${appPath}/database/migrations" ]]; then
  echo "Running migrations"
  runWithEnv "${aceCommand} migration:run --force"
fi

createService "${serviceCommand}" \
  --environmentFile "${envFile}" \
  --description "${serviceName} (AdonisJS)" \
  --writtenBy "cosyses AdonisJS"
