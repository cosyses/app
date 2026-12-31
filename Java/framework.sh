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

# Runs the Maven wrapper of the project. Java takes the home from /etc/passwd, which www-data can not write to
runMaven()
{
  runInApp env MAVEN_OPTS="-Duser.home=${userHome}" ./mvnw --batch-mode --no-transfer-progress "$@"
}
