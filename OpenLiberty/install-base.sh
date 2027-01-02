#!/bin/bash -e

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Creates a Jakarta EE project for Open Liberty (Java, Maven) in a directory, or takes over the Maven project the directory
already has, which needs the Maven wrapper (mvnw) and the plugin liberty-maven-plugin with the goals create,
install-feature and deploy. The plugin builds a server with the features the project needs in target/liberty, which is
moved to .server in production. Writes the settings to .env, builds the project and runs it as a service. Java has to be installed (cosyses Java 25), for a new
project also Maven (cosyses Maven 3.9).

The variables in .env are exported to the server (the file is read by bash). A new project uses them in
src/main/liberty/config/server.xml: HTTP_PORT, DATABASE_DRIVER, DATABASE_JDBC_URL, DATABASE_USER and DATABASE_PASSWORD.

OPTIONS:
  --help              Show this message
  --appPath           Directory of the project
  --user              System user who owns the project and runs it, default: the owner of the directory, www-data if it
                      is root or the directory does not exist
  --mode              production or development (liberty:dev, shows changed files), default: production
  --hostName          Host name of the application, not used by Open Liberty
  --port              HTTP port, default: 8080
  --databaseHost      PostgreSQL host, default: none (a new project uses H2 in its directory data)
  --databasePort      PostgreSQL port, default: 5432
  --databaseName      Database name, default: openliberty
  --databaseUser      Database user, default: openliberty
  --databasePassword  Database password
  --demo              Create a new project with a demo start page and a form (yes/no), default: no
  --serviceName       Name of the service, default: openliberty, "-" for no service
  --start             Start (or restart) the service now (yes/no), default: yes

Example: ${scriptFileName} --appPath /var/www/openliberty --databaseHost localhost --databasePassword secret
EOF
}

if [[ -z "${cosysesPath}" ]]; then
  >&2 echo "No cosyses path exported!"
  echo ""
  exit 1
fi

# Set by the version specific install.sh which sources this script
if [[ -z "${openLibertyJavaVersion}" ]]; then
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

frameworkName="openliberty"
frameworkPort="8080"
source "${cosysesPath}/Cosyses/framework.sh"
source "${cosysesPath}/Java/framework.sh"

requireJava "${openLibertyJavaVersion}"

# Open Liberty replaces ${...} in the values of variables, too, and has no escape character for it
if [[ "${databaseUser}" == *'${'* ]]; then
  >&2 echo "Open Liberty can not use a database user with \${ in the name"
  exit 1
fi

createCommand="-"
if [[ ! -f "${appPath}/pom.xml" ]]; then
  if [[ ! -x "$(command -v mvn)" ]]; then
    >&2 echo "A new project needs Maven, install it first (cosyses Maven 3.9)"
    exit 1
  fi
  createCommand="mkdir project && cp -r $(printf '%q' "${cosysesPath}/OpenLiberty/project")/. project/"
  if [[ "${demo}" == "yes" ]]; then
    createCommand+=" && rm project/src/main/webapp/index.html"
    createCommand+=" && cp -r $(printf '%q' "${cosysesPath}/OpenLiberty/demo")/. project/"
  fi
  createCommand+="$(projectChanges)"
  # Java takes the home from /etc/passwd, which www-data can not write to
  createCommand+=" && (cd project && MAVEN_OPTS=$(printf '%q' "-Duser.home=${userHome}") mvn --batch-mode --quiet"
  createCommand+=" org.apache.maven.plugins:maven-wrapper-plugin:3.3.4:wrapper -Dtype=only-script)"
fi

cosyses \
  --applicationName Cosyses \
  --applicationScript create-project.sh \
  --appPath "${appPath}" \
  --projectFile pom.xml \
  --createCommand "${createCommand}" \
  --user "${user}"

if [[ ! -f "${appPath}/mvnw" ]]; then
  >&2 echo "The project has no Maven wrapper, create it with: mvn wrapper:wrapper"
  exit 1
fi

# Quotes a value for bash
quotedValue()
{
  jq -rn --arg value "${1}" '$value | @sh'
}

# Prints the password for Open Liberty. It decodes {xor} after it replaced ${...}, so this notation keeps such a password
# as it is. It does not protect it, the file is only readable for the project user and its group
passwordValue()
{
  local byte
  if [[ "${1}" != *'${'* ]] && [[ "${1}" != "{"* ]]; then
    quotedValue "${1}"
    return 0
  fi
  quotedValue "{xor}$(
    for byte in $(printf '%s' "${1}" | od -An -v -tu1); do
      # shellcheck disable=SC2059
      printf "\\x$(printf '%x' $((byte ^ 95)))"
    done | base64 -w 0
  )"
}

createEnvFile
setEnvValue HTTP_PORT "${port}"
if [[ -n "${databaseHost}" ]]; then
  setEnvValue DATABASE_DRIVER "org.postgresql.Driver"
  setEnvValue DATABASE_JDBC_URL "$(quotedValue "$(jdbcUrl)")"
  setEnvValue DATABASE_USER "$(quotedValue "${databaseUser}")"
  setEnvValue DATABASE_PASSWORD "$(passwordValue "${databasePassword}")"
elif ! hasEnvValue DATABASE_JDBC_URL; then
  # With the whole path, because every build empties the directory of the server
  setEnvValue DATABASE_JDBC_URL "$(quotedValue "jdbc:h2:file:${appPath}/data/app")"
fi

waitForDatabase

echo "Building project"
runMaven -DskipTests clean package

serverCommand="target/liberty/wlp/bin/server"
if [[ ! -x "${appPath}/${serverCommand}" ]]; then
  >&2 echo "The build wrote no server to: ${appPath}/target/liberty, the project needs the goals create, install-feature and deploy of liberty-maven-plugin"
  exit 1
fi

if [[ "${mode}" == "production" ]]; then
  replaceServer target/liberty/wlp
  serviceCommand="exec .server/bin/server run"
else
  serviceCommand="MAVEN_OPTS=$(printf '%q' "-Duser.home=${userHome}") exec ./mvnw --batch-mode --no-transfer-progress"
  serviceCommand+=" liberty:dev -DlibertyDebug=false -DskipTests"
fi

createService "${serviceCommand}" \
  --environmentFile "${envFile}" \
  --description "${serviceName} (Open Liberty)" \
  --writtenBy "cosyses OpenLiberty"
