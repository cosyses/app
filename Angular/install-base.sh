#!/bin/bash -e

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Creates an Angular project in a directory, or takes over the project the directory already has. Installs its packages,
builds it and runs it as a service. Node.js has to be installed (cosyses Node.js 26.13), for the production mode of a
project without server-side rendering also sirv, which serves the built files (cosyses Sirv 3.0).

With server-side rendering, the variables in .env are exported to the server (the file is read by bash): PORT,
NG_ALLOWED_HOSTS and with a database host DATABASE_URL (postgresql://user:password@host:port/name).

OPTIONS:
  --help              Show this message
  --appPath           Directory of the project
  --user              System user who owns the project and runs it, default: the owner of the directory, www-data if it
                      is root or the directory does not exist
  --ssr               Create a new project with server-side rendering (yes/no), default: no
  --mode              production (ng build) or development (ng serve, reloads changed files), default: production
  --hostName          Host name of the application, the server answers no others, several separated by comma, default:
                      localhost
  --port              HTTP port, default: 4200
  --databaseHost      PostgreSQL host, only used with server-side rendering, default: none
  --databasePort      PostgreSQL port, default: 5432
  --databaseName      Database name, default: angular
  --databaseUser      Database user, default: angular
  --databasePassword  Database password
  --demo              Create a new project with a demo start page and a form, which keeps its entries in the browser, or
                      with server-side rendering in the database or in SQLite (app.db) without one (yes/no), default: no
  --serviceName       Name of the service, default: angular, "-" for no service
  --start             Start (or restart) the service now (yes/no), default: yes

Example: ${scriptFileName} --appPath /var/www/angular --hostName www.example.com --ssr yes
EOF
}

if [[ -z "${cosysesPath}" ]]; then
  >&2 echo "No cosyses path exported!"
  echo ""
  exit 1
fi

# Set by the version specific install.sh which sources this script
if [[ -z "${angularVersion}" ]] || [[ -z "${angularNodeVersion}" ]]; then
  >&2 echo "No Angular and Node.js version specified!"
  echo ""
  exit 1
fi

appPath=
user=
ssr=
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

frameworkName="angular"
frameworkPort="4200"
source "${cosysesPath}/Cosyses/framework.sh"

if [[ -z "${ssr}" ]]; then
  ssr="no"
fi

requireNode "${angularNodeVersion}"

export NG_CLI_ANALYTICS=false

# Angular 19 has other file names, and its generator asks for the newest 19 instead of this version
angularMajor="${angularVersion%%.*}"
demoPath="${cosysesPath}/Angular/demo"
if [[ "${angularMajor}" -lt 20 ]]; then
  demoPath+="-19"
fi
createCommand="npx --yes '@angular/cli@~${angularVersion}.0' new app --directory project --style css --skip-git --skip-install --defaults"
if [[ "${ssr}" == "yes" ]]; then
  createCommand+=" --ssr"
  if [[ "${angularMajor}" -lt 20 ]]; then
    createCommand+=" --server-routing"
  fi
  demoPath+="/server"
else
  demoPath+="/browser"
  createCommand+=" --no-ssr"
fi
createCommand+=" && printf '\n.env\napp.db\n' >> project/.gitignore"
if [[ -n "${angularPackages}" ]]; then
  if [[ "${ssr}" == "yes" ]]; then
    angularPackages+=" ${angularServerPackages}"
  fi
  createCommand+=" && (cd project && npm pkg set ${angularPackages})"
fi
if [[ "${demo}" == "yes" ]]; then
  createCommand+=" && cp $(printf '%q' "${cosysesPath}/Node.js/demo/browser/style.css") project/src/styles.css"
  if [[ "${ssr}" == "yes" ]]; then
    createCommand+=" && cp $(printf '%q' "${cosysesPath}/Node.js/demo/server")/*.ts project/src/"
    # The database driver stays in node_modules instead of the bundle
    createCommand+=" && jq '.projects.app.architect.build.options.externalDependencies = [\"pg\"]' project/angular.json > angular.json && mv angular.json project/"
  else
    createCommand+=" && cp $(printf '%q' "${cosysesPath}/Node.js/demo/browser/notes.ts") project/src/app/"
  fi
  createCommand+=" && cp -r $(printf '%q' "${demoPath}")/. project/"
  if [[ "${ssr}" == "yes" ]]; then
    createCommand+=" && cd project && npm pkg set 'dependencies.pg=^8.23.0' 'devDependencies[@types/pg]=^8.23.0'"
  fi
fi

cosyses \
  --applicationName Cosyses \
  --applicationScript create-project.sh \
  --appPath "${appPath}" \
  --projectFile angular.json \
  --installCommand "if [[ -f package-lock.json ]]; then npm ci; else npm install; fi" \
  --createCommand "${createCommand}" \
  --user "${user}"

createEnvFile
setEnvValue PORT "${port}"
setEnvValue NG_ALLOWED_HOSTS "${hostName}"
if [[ "${angularMajor}" -lt 20 ]]; then
  # Its development server has no option for the names, but the Vite it uses reads this variable
  setEnvValue __VITE_ADDITIONAL_SERVER_ALLOWED_HOSTS "${hostName}"
fi
if [[ -n "${databaseHost}" ]]; then
  setEnvValue DATABASE_URL "$(databaseUrl)"
  waitForDatabase
fi

if [[ "${mode}" == "production" ]]; then
  echo "Building project"
  runInApp npm run build
  # dist/<project>/server/server.mjs with server-side rendering, otherwise only dist/<project>/browser
  serverFile=$(cd "${appPath}" && find dist -path "*/server/server.mjs" -not -path "*/node_modules/*" | head -n 1)
  browserPath=$(cd "${appPath}" && find dist -type d -name browser | head -n 1)
  if [[ -n "${serverFile}" ]]; then
    serviceCommand="export NODE_ENV=production; exec node $(printf '%q' "${serverFile}")"
  elif [[ -n "${browserPath}" ]]; then
    requireSirv
    serviceCommand="exec sirv $(printf '%q' "${browserPath}") --single --etag --host 0.0.0.0 --port ${port}"
  else
    >&2 echo "The build wrote neither a server nor files for the browser to: ${appPath}/dist"
    exit 1
  fi
else
  serviceCommand="exec node_modules/.bin/ng serve --host 0.0.0.0 --port ${port}"
  if [[ "${angularMajor}" -ge 20 ]]; then
    IFS=',' read -r -a hostNames <<< "${hostName}"
    for allowedHost in "${hostNames[@]}"; do
      serviceCommand+=" --allowed-hosts $(printf '%q' "${allowedHost}")"
    done
  fi
fi

createService "export NG_CLI_ANALYTICS=false; ${serviceCommand}" \
  --environmentFile "${envFile}" \
  --description "${serviceName} (Angular)" \
  --writtenBy "cosyses Angular"
