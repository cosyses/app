#!/bin/bash -e

# Creates and runs a website of a static site generator for Node.js. Sourced by the version specific install.sh of a
# generator (e.g. VitePress/1.6/Ubuntu/install.sh), which sets before:
#   siteTitle               name of the generator, e.g. VitePress
#   siteNodeVersion         oldest version of Node.js it runs with
#   siteCreateCommand       creates the project in the directory project
#   sitePackages            packages with their version, as arguments of npm pkg set
#   siteDemoPath            directory with the demo page
#   siteCommand             command line tool of the generator, e.g. node_modules/.bin/vitepress
#   siteDevelopmentCommand  its command for the development server, e.g. dev
#   siteDevelopmentOptions  options of that command besides --host and --port
#   siteBuildPath           directory the build writes, relative to that of the website (with siteSourceOption: the project)
#   siteHostNote            which host names the development server answers, for the help
#   frameworkName           default name of the service, e.g. vitepress
#   frameworkPort           default HTTP port
# and optionally:
#   siteDemoScriptPath      directory in the project for the shared script of the demo page, default: it has its own
#   siteBuildCommand        its command for the build, default: build
#   siteSourceOption        option for the directory of the website, if it is not an argument after the command
#   siteHostOption          option for the address of the development server, default: --host 0.0.0.0
#   siteDemoRemove          files of a new project the demo replaces, separated by spaces

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Creates a ${siteTitle} project in a directory, or takes over the project the directory already has. Installs its
packages, builds the website and runs it as a service. Node.js has to be installed (cosyses Node.js 24.13), for the
production mode also sirv, which serves the built files (cosyses Sirv 3.0).

The website consists of static files and has no server of its own, so the options for a database other frameworks have
(--databaseHost, ...) are accepted, but not used.

OPTIONS:
  --help         Show this message
  --appPath      Directory of the project (with package.json)
  --sourcePath   Directory of the website in the project, e.g. docs, default: . (the project itself)
  --user         System user who owns the project and runs it, default: the owner of the directory, www-data if it is
                 root or the directory does not exist
  --mode         production (builds the website and serves the files in ${siteBuildPath}) or development (development
                 server, reloads changed files), default: production
  --hostName     Host name of the website, several separated by comma, default: localhost
                 ${siteHostNote}
  --port         HTTP port, default: ${frameworkPort}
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

for siteSetting in siteTitle siteNodeVersion siteCreateCommand sitePackages siteDemoPath siteCommand siteDevelopmentCommand siteBuildPath siteHostNote frameworkName frameworkPort; do
  if [[ -z "${!siteSetting}" ]]; then
    >&2 echo "No ${siteSetting} specified!"
    echo ""
    exit 1
  fi
done

appPath=
sourcePath=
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

source "${cosysesPath}/Cosyses/framework.sh"

if [[ -z "${sourcePath}" ]]; then
  sourcePath="."
fi

requireNode "${siteNodeVersion}"
if [[ "${mode}" == "production" ]]; then
  requireSirv
fi

createCommand="${siteCreateCommand}"
createCommand+=" && printf '\n.env\n' >> project/.gitignore"
if [[ "${demo}" == "yes" ]]; then
  if [[ -n "${siteDemoRemove}" ]]; then
    createCommand+=" && (cd project && rm -r ${siteDemoRemove})"
  fi
  createCommand+=" && cp -r $(printf '%q' "${siteDemoPath}")/. project/"
  if [[ -n "${siteDemoScriptPath}" ]]; then
    createCommand+=" && cp $(printf '%q' "${cosysesPath}/Node.js/demo/browser/notes.ts") project/${siteDemoScriptPath}/"
  fi
fi
createCommand+=" && cd project && npm pkg set name=${frameworkName} ${sitePackages}"

cosyses \
  --applicationName Cosyses \
  --applicationScript create-project.sh \
  --appPath "${appPath}" \
  --projectFile package.json \
  --createCommand "${createCommand}" \
  --user "${user}"

if [[ ! -d "${appPath}/${sourcePath}" ]]; then
  >&2 echo "The project has no directory: ${sourcePath}"
  exit 1
fi

createEnvFile
# Read by the configuration of new VitePress projects
setEnvValue ALLOWED_HOSTS "${hostName}"

sourceArgument=$(printf '%q' "${sourcePath}")
filesPath="${sourcePath}/${siteBuildPath}"
if [[ -n "${siteSourceOption}" ]]; then
  filesPath="${siteBuildPath}"
  # Without the option the configuration of the project decides
  if [[ "${sourcePath}" == "." ]]; then
    sourceArgument=
  else
    sourceArgument="${siteSourceOption}=${sourceArgument}"
  fi
fi

if [[ "${mode}" == "production" ]]; then
  echo "Building website"
  runInApp bash -c "${siteCommand} ${siteBuildCommand:-build} ${sourceArgument}"
  serviceCommand="exec sirv $(printf '%q' "${filesPath}") --etag --host 0.0.0.0 --port ${port}"
else
  serviceCommand="exec ${siteCommand} ${siteDevelopmentCommand} ${sourceArgument} ${siteHostOption---host 0.0.0.0} --port ${port} ${siteDevelopmentOptions}"
fi

createService "${serviceCommand}" \
  --environmentFile "${envFile}" \
  --description "${serviceName} (${siteTitle})" \
  --writtenBy "cosyses ${siteTitle}"
