#!/bin/bash -e

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Creates a Grails project (Groovy, Gradle, with GSP, Hibernate, H2 and PostgreSQL) with the generator of Grails from Maven
Central in a directory, or takes over the Grails project the directory already has. Writes its settings to
config/application.properties, builds it and runs it as a service with this file as additional configuration. Java has to
be installed (cosyses Java 25), for a new project also Gradle (cosyses Gradle 9.9) and for the development mode Watchexec
(cosyses Watchexec 2.10).

OPTIONS:
  --help              Show this message
  --appPath           Directory of the project
  --user              System user who owns the project and runs it, default: the owner of the directory, www-data if it
                      is root or the directory does not exist
  --mode              production (builds the war and runs it) or development (bootRun, pages change with the next
                      request, changed classes are compiled and the application starts again), default: production
  --hostName          Host name of the application, not used by Grails
  --port              HTTP port, default: 8080
  --databaseHost      PostgreSQL host, default: none (a new project uses H2)
  --databasePort      PostgreSQL port, default: 5432
  --databaseName      Database name, default: grails
  --databaseUser      Database user, default: grails
  --databasePassword  Database password
  --demo              Create a new project with a demo start page and a form (yes/no), default: no
  --serviceName       Name of the service, default: grails, "-" for no service
  --start             Start (or restart) the service now (yes/no), default: yes

Example: ${scriptFileName} --appPath /var/www/grails --databaseHost localhost --databasePassword secret
EOF
}

if [[ -z "${cosysesPath}" ]]; then
  >&2 echo "No cosyses path exported!"
  echo ""
  exit 1
fi

# Set by the version specific install.sh which sources this script
if [[ -z "${grailsJavaVersion}" ]]; then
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

frameworkName="grails"
frameworkPort="8080"
source "${cosysesPath}/Cosyses/framework.sh"
source "${cosysesPath}/Java/framework.sh"

requireJava "${grailsJavaVersion}"
if [[ "${mode}" == "development" ]] && [[ ! -x "$(command -v watchexec)" ]]; then
  >&2 echo "The development mode needs Watchexec, install it first (cosyses Watchexec 2.10)"
  exit 1
fi

createCommand="-"
if [[ ! -f "${appPath}/build.gradle" ]]; then
  if [[ -n "${grailsGeneratorVersion}" ]]; then
    createCommand="$(downloadGenerator "https://github.com/grails/grails-forge/releases/download/v${grailsGeneratorVersion}/grails-cli-${grailsGeneratorVersion}.zip" "${grailsGeneratorChecksum}")"
    generatorPath="grails-cli-${grailsGeneratorVersion}/lib"
  elif [[ ! -x "$(command -v gradle)" ]]; then
    >&2 echo "A new project needs Gradle, install it first (cosyses Gradle 9.9)"
    exit 1
  else
    createCommand="export GRADLE_USER_HOME=$(printf '%q' "${gradleHome}")"
    createCommand+=" && cp -r $(printf '%q' "${cosysesPath}/Grails/generator") generator"
    createCommand+=" && (cd generator && gradle --no-daemon --quiet generator)"
    generatorPath="generator/libs"
  fi
  createCommand+=" && java -cp '${generatorPath}/*' org.grails.forge.cli.Application create-app app.app --jdk=${grailsJavaVersion}"
  createCommand+=" && mv app project"
  createCommand+="$(projectChanges)"
  # The generator only adds one database
  createCommand+=" && sed -i 's/^    runtimeOnly \"com.h2database:h2\"\$/&\\n    runtimeOnly \"org.postgresql:postgresql\"/' project/build.gradle"
  createCommand+=" && printf '\n/config/application.properties\n/data/\n/prodDb*\n/.server/\n' >> project/.gitignore"
  if [[ "${demo}" == "yes" ]]; then
    createCommand+=" && cp -r $(printf '%q' "${cosysesPath}/Grails/demo")/. project/"
  fi
fi

cosyses \
  --applicationName Cosyses \
  --applicationScript create-project.sh \
  --appPath "${appPath}" \
  --projectFile build.gradle \
  --createCommand "${createCommand}" \
  --user "${user}"

# Spring Boot reads this file in the working directory, its values replace those in grails-app/conf
createPropertiesFile
setEnvValue server.port "${port}"
if [[ -n "${databaseHost}" ]]; then
  setEnvValue dataSource.url "$(jdbcUrl)"
  setEnvValue dataSource.driverClassName "org.postgresql.Driver"
  setEnvValue dataSource.username "$(springValue "${databaseUser}")"
  setEnvValue dataSource.password "$(springValue "${databasePassword}")"
fi

waitForDatabase

prepareGradle
if [[ "${mode}" == "production" ]]; then
  echo "Building project"
  runGradle --quiet assemble

  warFile=$(find "${appPath}/build/libs" -maxdepth 1 \( -name "*.war" -o -name "*.jar" \) ! -name "*-plain.*" ! -name "*-sources.jar" ! -name "*-javadoc.jar" | head -n 1)
  if [[ -z "${warFile}" ]]; then
    >&2 echo "The build wrote no war file to: ${appPath}/build/libs"
    exit 1
  fi
  # The running application keeps its file, until it is started again with the new one
  runInApp mkdir -p .server
  runInApp mv -f "${warFile}" ".server/app.war"
  serviceCommand="exec java -jar .server/app.war"
else
  # Downloads the dependencies now, so the service starts quickly and a project that does not compile is noticed here
  echo "Compiling project"
  runGradle --quiet testClasses
  # The process of Gradle stays for ten minutes, so the next compilation is faster
  compileCommand="${gradleCommand} --quiet ${gradleOptions} -Dorg.gradle.daemon.idletimeout=600000 classes"
  serviceCommand="export GRADLE_USER_HOME=$(printf '%q' "${gradleHome}");"
  serviceCommand+=" watchexec --postpone --exts groovy,java,yml,properties --ignore 'build/**' --ignore '.gradle/**'"
  serviceCommand+=" --shell bash -- $(printf '%q' "${compileCommand}") &"
  serviceCommand+=" exec ${gradleCommand} --no-daemon --quiet ${gradleOptions} bootRun"
fi

createService "${serviceCommand}" \
  --description "${serviceName} (Grails)" \
  --writtenBy "cosyses Grails"
