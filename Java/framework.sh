#!/bin/bash -e

# Functions for the routines of Java frameworks (e.g. Quarkus/install-base.sh), sourced after Cosyses/framework.sh

# Fails if there is no Java of the version or newer, sets javaVersion to the one installed
requireJava()
{
  javaVersion=$(java -XshowSettings:properties -version 2>&1 | grep -oP 'java\.specification\.version = \K[0-9]+' || true)
  if [[ -z "${javaVersion}" ]] || [[ "${javaVersion}" -lt "${1}" ]]; then
    >&2 echo "Java ${1} or newer is needed, install it first (e.g. cosyses Java 25)"
    return 1
  fi
}

# Escapes a value for a properties file. A framework that replaces ${...} in values needs its own escaping for that before
propertyValue()
{
  jq -rn --arg value "${1}" '$value | gsub("\\\\"; "\\\\")'
}

# Escapes a value for a properties file of Spring: the backslash, and ${ which Spring would replace
springValue()
{
  jq -rn --arg value "${1}" '$value | gsub("\\\\"; "\\\\") | gsub("\\$\\{"; "\\\\${")'
}

# Prints the JDBC URL of the PostgreSQL database, without user and password, because it appears in logs
jdbcUrl()
{
  echo "jdbc:postgresql://${databaseHost}:${databasePort}/$(jq -rn --arg name "${databaseName}" '$name | @uri')"
}

# Creates config/application.properties, which setEnvValue writes to from then on
createPropertiesFile()
{
  # shellcheck disable=SC2034
  envFile="${appPath}/config/application.properties"
  if [[ ! -d "${appPath}/config" ]]; then
    install -d -o "${user}" -g "$(id -gn "${user}")" "${appPath}/config"
  fi
  createEnvFile
}

# Moves a server that the build wrote to a directory in target to .server, where the service runs it. The next build
# empties target, but the running server keeps its files until its replacement is ready
replaceServer()
{
  stopService
  runInApp rm -rf .server
  runInApp mv "${1}" .server
}

# Gradle takes the home from /etc/passwd otherwise, which www-data can not write to
gradleHome="${GRADLE_USER_HOME:-${userHome}/.gradle}"

# Sets gradleCommand and gradleOptions for the Gradle project in appPath
prepareGradle()
{
  local wrapperVersion
  # The wrapper downloads its version of Gradle, which is not necessary if the same one is installed
  gradleCommand="./gradlew"
  wrapperVersion=$(grep -oP 'distributionUrl=.*gradle-\K[0-9.]+(?=-)' "${appPath}/gradle/wrapper/gradle-wrapper.properties" 2>/dev/null || true)
  if [[ -x "$(command -v gradle)" ]] && [[ -d "/opt/gradle/${wrapperVersion:-none}" ]]; then
    gradleCommand="/opt/gradle/${wrapperVersion}/bin/gradle"
  fi
  # Kotlin in the process of Gradle, instead of a further one that stays behind
  gradleOptions="--console=plain -Pkotlin.compiler.execution.strategy=in-process"
}

# Runs tasks of the Gradle project, after prepareGradle
runGradle()
{
  # Without the quotes, because these are several options
  # shellcheck disable=SC2086
  runInApp env GRADLE_USER_HOME="${gradleHome}" "${gradleCommand}" --no-daemon ${gradleOptions} "$@"
}

# Builds a Gradle project with the plugin application. Sets gradleCommand and gradleOptions for further calls, and
# startScript to the script that starts the application
buildWithGradle()
{
  prepareGradle
  runGradle installDist

  startScript=$(cd "${appPath}" && find build/install -mindepth 3 -maxdepth 3 -path "*/bin/*" ! -name "*.bat" | head -n 1)
  if [[ -z "${startScript}" ]]; then
    >&2 echo "The build wrote no start script to: ${appPath}/build/install"
    return 1
  fi
}

# Runs the Maven wrapper of the project. Java takes the home from /etc/passwd, which www-data can not write to
runMaven()
{
  runInApp env MAVEN_OPTS="-Duser.home=${userHome}" ./mvnw --batch-mode --no-transfer-progress "$@"
}
