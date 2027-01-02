#!/bin/bash -e

# Creates and runs a web application written in Java or Kotlin with a framework that has no generator. Sourced by the
# version specific install.sh of a framework (e.g. Javalin/7.3/Ubuntu/install.sh), which sets:
#   javaFramework          name of the framework, also that of its directory with project/ and demo/
#   javaFrameworkVersion   oldest version of Java the framework runs with
#   javaFrameworkLanguage  language of new projects, default: Java
#   javaVariables          further variables of .env, for the help, default: none
#   frameworkName          default name of the service and the database
#   frameworkTitle         name of the framework in texts, default: javaFramework
#   frameworkPort          default HTTP port, default: 8080
#   javaFrameworkRelease   exact version of the framework in new projects, default: the one in build.gradle.kts
#   javaProjectSuffix      an older version whose projects need other files: these are in project-<suffix> and
#                          demo-<suffix> and replace those of the same name
#   javaProjectChanges     smaller changes for an older version, see projectChanges in Java/framework.sh
# New projects consist of Java/web/project and <Framework>/project, the demo adds Java/web/demo (Java only, unless
# sharedDemo is "no") and <Framework>/demo. The versions of the libraries are in the build.gradle.kts of both

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Creates a project with ${frameworkTitle} (${javaFrameworkLanguage}, Gradle) in a directory, or takes over the Gradle project the directory
already has, which needs the plugin application. Writes its settings to .env, builds it and runs it as a service. Java
has to be installed (cosyses Java 25), for a new project also Gradle (cosyses Gradle 9.9) and for the development mode
Watchexec (cosyses Watchexec 2.10).

The variables in .env are exported to the application (the file is read by bash): PORT, which a new project reads, and
with a database host DATABASE_URL (postgresql://user:password@host:port/name).${javaVariables:+ ${javaVariables}}

OPTIONS:
  --help              Show this message
  --appPath           Directory of the project
  --user              System user who owns the project and runs it, default: the owner of the directory, www-data if it
                      is root or the directory does not exist
  --mode              production or development (builds the application and starts it again after changes), default:
                      production
  --hostName          Host name of the application, not used by ${frameworkTitle}
  --port              HTTP port, default: ${frameworkPort}
  --databaseHost      PostgreSQL host, default: none
  --databasePort      PostgreSQL port, default: 5432
  --databaseName      Database name, default: ${frameworkName}
  --databaseUser      Database user, default: ${frameworkName}
  --databasePassword  Database password
  --demo              Create a new project with a demo start page and a form, which keeps its entries in the database, or
                      in H2 (directory data) without one (yes/no), default: no
  --serviceName       Name of the service, default: ${frameworkName}, "-" for no service
  --start             Start (or restart) the service now (yes/no), default: yes

Example: ${scriptFileName} --appPath /var/www/${frameworkName} --databaseHost localhost --databasePassword secret
EOF
}

if [[ -z "${cosysesPath}" ]]; then
  >&2 echo "No cosyses path exported!"
  echo ""
  exit 1
fi

if [[ -z "${javaFramework}" ]] || [[ -z "${javaFrameworkVersion}" ]] || [[ -z "${frameworkName}" ]]; then
  >&2 echo "No framework specified!"
  echo ""
  exit 1
fi

frameworkTitle="${frameworkTitle:-${javaFramework}}"
frameworkPort="${frameworkPort:-8080}"
javaFrameworkLanguage="${javaFrameworkLanguage:-Java}"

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
source "${cosysesPath}/Cosyses/framework.sh"
source "${cosysesPath}/Java/framework.sh"

requireJava "${javaFrameworkVersion}"
if [[ "${mode}" == "development" ]] && [[ ! -x "$(command -v watchexec)" ]]; then
  >&2 echo "The development mode needs Watchexec, install it first (cosyses Watchexec 2.10)"
  exit 1
fi

projectFile="settings.gradle.kts"
if [[ -f "${appPath}/settings.gradle" ]]; then
  projectFile="settings.gradle"
fi

createCommand="-"
if [[ ! -f "${appPath}/${projectFile}" ]]; then
  if [[ ! -x "$(command -v gradle)" ]]; then
    >&2 echo "A new project needs Gradle, install it first (cosyses Gradle 9.9)"
    exit 1
  fi
  # The wrapper is created in an empty project, which needs no downloads
  createCommand="export GRADLE_USER_HOME=$(printf '%q' "${gradleHome}"); mkdir project"
  createCommand+=" && (cd project && touch settings.gradle.kts && gradle --no-daemon --quiet wrapper)"
  templates=("Java/web/project" "${javaFramework}/project")
  if [[ -n "${javaProjectSuffix}" ]]; then
    templates+=("${javaFramework}/project-${javaProjectSuffix}")
  fi
  if [[ "${demo}" == "yes" ]]; then
    # The demo replaces the start page of a new project
    if [[ "${sharedDemo:-yes}" == "yes" ]]; then
      templates+=("Java/web/demo")
    fi
    templates+=("${javaFramework}/demo")
    if [[ -n "${javaProjectSuffix}" ]]; then
      templates+=("${javaFramework}/demo-${javaProjectSuffix}")
    fi
  fi
  for template in "${templates[@]}"; do
    createCommand+=" && cp -r $(printf '%q' "${cosysesPath}/${template}")/. project/"
  done
  if [[ -n "${javaFrameworkRelease}" ]]; then
    createCommand+=" && sed -i -E 's/^(val [A-Za-z]+Version = ).*/\1\"${javaFrameworkRelease}\"/' project/build.gradle.kts"
  fi
  createCommand+="$(projectChanges)"
fi

cosyses \
  --applicationName Cosyses \
  --applicationScript create-project.sh \
  --appPath "${appPath}" \
  --projectFile "${projectFile}" \
  --createCommand "${createCommand}" \
  --user "${user}"

createEnvFile
setEnvValue PORT "${port}"
if [[ -n "${databaseHost}" ]]; then
  setEnvValue DATABASE_URL "$(databaseUrl)"
fi

waitForDatabase

echo "Building project"
buildWithGradle

if [[ "${mode}" == "production" ]]; then
  serviceCommand="exec $(printf '%q' "${startScript}")"
else
  # The process of Gradle stays for ten minutes, so the next build is faster
  buildCommand="${gradleCommand} --quiet ${gradleOptions} -Dorg.gradle.daemon.idletimeout=600000 installDist"
  serviceCommand="export GRADLE_USER_HOME=$(printf '%q' "${gradleHome}");"
  serviceCommand+=" exec watchexec --restart --exts java,kt,kts,yaml,yml,conf,properties,html,css"
  serviceCommand+=" --ignore 'build/**' --ignore '.gradle/**'"
  serviceCommand+=" --shell bash -- $(printf '%q' "${buildCommand} && exec $(printf '%q' "${startScript}")")"
fi

createService "${serviceCommand}" \
  --environmentFile "${envFile}" \
  --description "${serviceName} (${frameworkTitle})" \
  --writtenBy "cosyses ${javaFramework}"
