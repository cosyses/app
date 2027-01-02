#!/bin/bash -e

# Functions for the routines of Java frameworks (e.g. Quarkus/install-base.sh), sourced after Cosyses/framework.sh

# Fails if there is no Java of the version or newer, sets javaVersion to the one installed. The version specific install.sh
# of an older version that does not work with the newest Java sets javaNewestVersion
requireJava()
{
  javaVersion=$(java -XshowSettings:properties -version 2>&1 | grep -oP 'java\.specification\.version = \K[0-9]+' || true)
  if [[ -z "${javaVersion}" ]] || [[ "${javaVersion}" -lt "${1}" ]]; then
    >&2 echo "Java ${1} or newer is needed, install it first (e.g. cosyses Java $([[ -n "${javaNewestVersion}" ]] && echo "${1}" || echo 25))"
    return 1
  fi
  if [[ -n "${javaNewestVersion}" ]] && [[ "${javaVersion}" -gt "${javaNewestVersion}" ]]; then
    >&2 echo "This version does not work with Java ${javaVersion}, only up to Java ${javaNewestVersion}. Install an older one (cosyses Java ${1})"
    return 1
  fi
}

# Prints commands for createCommand, which download the archive of a generator for an older version and unpack it
# downloadGenerator <url> <SHA-256>
downloadGenerator()
{
  printf 'curl -sSfL -o generator.zip %q && echo %q | sha256sum --check --quiet && jar xf generator.zip' "${1}" "${2}  generator.zip"
}

# Prints commands for createCommand, which adapt the files of a new project to an older version of its framework. The
# version specific install.sh sets:
#   javaProjectChanges  list with a path in the project, a space and the expression for sed -E in each entry. Files that
#                       a project does not have are left out
#   jakartaVersion      10 or 9.1 for a server with this version of Jakarta EE
projectChanges()
{
  local change changes=("${javaProjectChanges[@]}")
  if [[ "${jakartaVersion}" == "10" ]]; then
    changes+=(
      "pom.xml s,^( *<version>)11\.0\.0</version>,\110.0.0</version>,"
      "src/main/webapp/WEB-INF/web.xml s/web-app_6_1/web-app_6_0/; s/version=\"6\.1\"/version=\"6.0\"/"
      "src/main/webapp/WEB-INF/beans.xml s/version=\"4\.1\"/version=\"4.0\"/"
      "src/main/resources/META-INF/persistence.xml s/version=\"3\.2\"/version=\"3.0\"/"
    )
  fi
  if [[ "${jakartaVersion}" == "9.1" ]]; then
    changes+=(
      "pom.xml s,^( *<version>)11\.0\.0</version>,\19.1.0</version>,"
      "src/main/webapp/WEB-INF/web.xml s/web-app_6_1/web-app_5_0/; s/version=\"6\.1\"/version=\"5.0\"/"
      "src/main/webapp/WEB-INF/beans.xml s/beans_4_1/beans_3_0/; s/version=\"4\.1\"/version=\"3.0\"/"
      "src/main/resources/META-INF/persistence.xml s/version=\"3\.2\"/version=\"3.0\"/"
    )
  fi
  for change in "${changes[@]}"; do
    printf ' && if [[ -f project/%s ]]; then sed -i -E %q project/%s; fi' "${change%% *}" "${change#* }" "${change%% *}"
  done
}

# Escapes a value for a properties file. A framework that replaces ${...} in values needs its own escaping for that before
propertyValue()
{
  jq -rn --arg value "${1}" '$value | gsub("\\\\"; "\\\\")'
}

# Escapes a value for a properties file of Spring: the backslash, and ${ which Spring would replace. Spring 5 has
# no escape character for it (springEscapes="placeholder"), so the $ comes from the default value of a placeholder that does
# not exist. Grails 6 replaces twice (springEscapes="placeholder-twice"), so the placeholder is protected the same way
springValue()
{
  if [[ "${springEscapes}" == "placeholder" ]]; then
    jq -rn --arg value "${1}" '$value | gsub("\\\\"; "\\\\") | gsub("\\$\\{"; "${cosyses.none:$}{")'
    return
  fi
  if [[ "${springEscapes}" == "placeholder-twice" ]]; then
    jq -rn --arg value "${1}" '$value | gsub("\\\\"; "\\\\") | gsub("\\$\\{"; "${cosyses.none:$}{cosyses.none:$}{")'
    return
  fi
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
