#!/bin/bash -e

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Creates a Ktor project (Kotlin, Gradle, with the Netty engine) in a directory, or takes over the Gradle project the
directory already has, which needs the plugin application. Writes its settings to .env, builds it and runs it as a
service. Java has to be installed (cosyses Java 25), for a new project also Gradle (cosyses Gradle 9.9) and for the
development mode Watchexec (cosyses Watchexec 2.10).

The variables in .env are exported to the application (the file is read by bash): PORT, which the configuration of a new
project reads, and with a database host DATABASE_URL (postgresql://user:password@host:port/name).

OPTIONS:
  --help              Show this message
  --appPath           Directory of the project
  --user              System user who owns the project and runs it, default: the owner of the directory, www-data if it
                      is root or the directory does not exist
  --mode              production or development (builds the application and starts it again after changes), default:
                      production
  --hostName          Host name of the application, not used by Ktor
  --port              HTTP port, default: 8080
  --databaseHost      PostgreSQL host, default: none
  --databasePort      PostgreSQL port, default: 5432
  --databaseName      Database name, default: ktor
  --databaseUser      Database user, default: ktor
  --databasePassword  Database password
  --demo              Create a new project with a demo start page and a form, which keeps its entries in the database, or
                      in H2 (directory data) without one (yes/no), default: no
  --serviceName       Name of the service, default: ktor, "-" for no service
  --start             Start (or restart) the service now (yes/no), default: yes

Example: ${scriptFileName} --appPath /var/www/ktor --databaseHost localhost --databasePassword secret
EOF
}

if [[ -z "${cosysesPath}" ]]; then
  >&2 echo "No cosyses path exported!"
  echo ""
  exit 1
fi

# Set by the version specific install.sh which sources this script
if [[ -z "${ktorJavaVersion}" ]]; then
  >&2 echo "No Java version specified!"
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

frameworkName="ktor"
frameworkPort="8080"
source "${cosysesPath}/Cosyses/framework.sh"
source "${cosysesPath}/Java/framework.sh"

requireJava "${ktorJavaVersion}"
if [[ "${mode}" == "development" ]] && [[ ! -x "$(command -v watchexec)" ]]; then
  >&2 echo "The development mode needs Watchexec, install it first (cosyses Watchexec 2.10)"
  exit 1
fi

# Gradle takes the home from /etc/passwd otherwise, which www-data can not write to
gradleHome="${GRADLE_USER_HOME:-${userHome}/.gradle}"

createCommand="-"
if [[ ! -f "${appPath}/settings.gradle.kts" ]]; then
  if [[ ! -x "$(command -v gradle)" ]]; then
    >&2 echo "A new project needs Gradle, install it first (cosyses Gradle 9.9)"
    exit 1
  fi
  # The wrapper is created in an empty project, which needs no downloads
  createCommand="export GRADLE_USER_HOME=$(printf '%q' "${gradleHome}"); mkdir project"
  createCommand+=" && (cd project && touch settings.gradle.kts && gradle --no-daemon --quiet wrapper)"
  createCommand+=" && cp -r $(printf '%q' "${cosysesPath}/Ktor/project")/. project/"
  if [[ "${demo}" == "yes" ]]; then
    createCommand+=" && cp -r $(printf '%q' "${cosysesPath}/Ktor/demo")/. project/"
  fi
fi

projectFile="settings.gradle.kts"
if [[ -f "${appPath}/settings.gradle" ]]; then
  projectFile="settings.gradle"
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

# The wrapper downloads its version of Gradle, which is not necessary if the same one is installed
gradleCommand="./gradlew"
wrapperVersion=$(grep -oP 'distributionUrl=.*gradle-\K[0-9.]+(?=-)' "${appPath}/gradle/wrapper/gradle-wrapper.properties" 2>/dev/null || true)
if [[ -x "$(command -v gradle)" ]] && [[ -d "/opt/gradle/${wrapperVersion:-none}" ]]; then
  gradleCommand="/opt/gradle/${wrapperVersion}/bin/gradle"
fi
# Kotlin in the process of Gradle, instead of a further one that stays behind
gradleOptions="--console=plain -Pkotlin.compiler.execution.strategy=in-process"

echo "Building project"
# Without the quotes, because these are several options
# shellcheck disable=SC2086
runInApp env GRADLE_USER_HOME="${gradleHome}" "${gradleCommand}" --no-daemon ${gradleOptions} installDist

startScript=$(cd "${appPath}" && find build/install -mindepth 3 -maxdepth 3 -path "*/bin/*" ! -name "*.bat" | head -n 1)
if [[ -z "${startScript}" ]]; then
  >&2 echo "The build wrote no start script to: ${appPath}/build/install"
  exit 1
fi

if [[ "${mode}" == "production" ]]; then
  serviceCommand="exec $(printf '%q' "${startScript}")"
else
  # The process of Gradle stays for ten minutes, so the next build is faster
  buildCommand="${gradleCommand} --quiet ${gradleOptions} -Dorg.gradle.daemon.idletimeout=600000 installDist"
  serviceCommand="export GRADLE_USER_HOME=$(printf '%q' "${gradleHome}");"
  serviceCommand+=" exec watchexec --restart --exts kt,kts,yaml,conf,properties,html,css --ignore 'build/**' --ignore '.gradle/**'"
  serviceCommand+=" --shell bash -- $(printf '%q' "${buildCommand} && exec $(printf '%q' "${startScript}")")"
fi

createService "${serviceCommand}" \
  --environmentFile "${envFile}" \
  --description "${serviceName} (Ktor)" \
  --writtenBy "cosyses Ktor"
