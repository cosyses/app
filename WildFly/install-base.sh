#!/bin/bash -e

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Creates a Jakarta EE project for WildFly (Java, Maven) in a directory, or takes over the Maven project the directory
already has, which needs the Maven wrapper (mvnw) and the plugin wildfly-maven-plugin with the goal package. The plugin
builds a server with the parts the project needs in target/server, which is moved to .server in production. Writes the
settings to .env, builds the project and runs it as a service. Java has to be installed (cosyses Java 25), for a new project also Maven (cosyses Maven 3.9).

The variables in .env are exported to the server (the file is read by bash). A new project uses them in
src/main/scripts/server.cli: DATABASE_DRIVER, DATABASE_JDBC_URL, DATABASE_USER and DATABASE_PASSWORD.

OPTIONS:
  --help              Show this message
  --appPath           Directory of the project
  --user              System user who owns the project and runs it, default: the owner of the directory, www-data if it
                      is root or the directory does not exist
  --mode              production or development (wildfly:dev, deploys changed files again), default: production
  --hostName          Host name of the application, not used by WildFly
  --port              HTTP port, default: 8080
  --managementPort    Port of the management interface, which only listens on localhost, default: 9990
  --databaseHost      PostgreSQL host, default: none (a new project uses H2 in its directory data)
  --databasePort      PostgreSQL port, default: 5432
  --databaseName      Database name, default: wildfly
  --databaseUser      Database user, default: wildfly
  --databasePassword  Database password
  --demo              Create a new project with a demo start page and a form (yes/no), default: no
  --serviceName       Name of the service, default: wildfly, "-" for no service
  --start             Start (or restart) the service now (yes/no), default: yes

Example: ${scriptFileName} --appPath /var/www/wildfly --databaseHost localhost --databasePassword secret
EOF
}

if [[ -z "${cosysesPath}" ]]; then
  >&2 echo "No cosyses path exported!"
  echo ""
  exit 1
fi

# Set by the version specific install.sh which sources this script
if [[ -z "${wildflyJavaVersion}" ]]; then
  >&2 echo "No Java version specified!"
  echo ""
  exit 1
fi

appPath=
user=
mode=
hostName=
port=
managementPort=
databaseHost=
databasePort=
databaseName=
databaseUser=
databasePassword=
demo=
serviceName=
start=
source "${cosysesPath}/prepare-parameters.sh"

frameworkName="wildfly"
frameworkPort="8080"
source "${cosysesPath}/Cosyses/framework.sh"
source "${cosysesPath}/Java/framework.sh"

requireJava "${wildflyJavaVersion}"

if [[ -z "${managementPort}" ]]; then
  managementPort="9990"
fi

createCommand="-"
if [[ ! -f "${appPath}/pom.xml" ]]; then
  if [[ ! -x "$(command -v mvn)" ]]; then
    >&2 echo "A new project needs Maven, install it first (cosyses Maven 3.9)"
    exit 1
  fi
  createCommand="mkdir project && cp -r $(printf '%q' "${cosysesPath}/WildFly/project")/. project/"
  if [[ "${demo}" == "yes" ]]; then
    createCommand+=" && rm project/src/main/webapp/index.html"
    createCommand+=" && cp -r $(printf '%q' "${cosysesPath}/WildFly/demo")/. project/"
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

# Escapes a value WildFly shall not change and quotes it for bash. WildFly replaces ${...} in the values of variables, too.
# $$ stands for $ then, but only in values with a complete ${...}
wildflyValue()
{
  jq -rn --arg value "${1}" '$value | if test("\\$\\{.*\\}") then gsub("\\$"; "$$") else . end | @sh'
}

createEnvFile
if [[ -n "${databaseHost}" ]]; then
  setEnvValue DATABASE_DRIVER "postgresql"
  setEnvValue DATABASE_JDBC_URL "$(wildflyValue "$(jdbcUrl)")"
  setEnvValue DATABASE_USER "$(wildflyValue "${databaseUser}")"
  setEnvValue DATABASE_PASSWORD "$(wildflyValue "${databasePassword}")"
elif ! hasEnvValue DATABASE_JDBC_URL; then
  # With the whole path, because every build empties the directory of the server
  setEnvValue DATABASE_JDBC_URL "$(wildflyValue "jdbc:h2:file:${appPath}/data/app")"
fi

waitForDatabase

echo "Building project"
runMaven -DskipTests clean package

if [[ ! -x "${appPath}/target/server/bin/standalone.sh" ]]; then
  >&2 echo "The build wrote no server to: ${appPath}/target/server, the project needs the goal package of wildfly-maven-plugin"
  exit 1
fi

serverArguments=(
  "-Djboss.bind.address=0.0.0.0"
  "-Djboss.http.port=${port}"
  "-Djboss.management.http.port=${managementPort}"
  # Names the server in its transactions, up to 23 characters
  "-Djboss.tx.node.id=${serviceName:0:23}"
)

if [[ "${mode}" == "production" ]]; then
  replaceServer target/server
  serviceCommand="exec .server/bin/standalone.sh $(printf '%q ' "${serverArguments[@]}")"
else
  # wildfly:dev deploys a directory with the name of the war file instead
  runInApp find target target/server/standalone/deployments -maxdepth 1 -type f -name "*.war" -delete
  serviceCommand="MAVEN_OPTS=$(printf '%q' "-Duser.home=${userHome}") exec ./mvnw --batch-mode --no-transfer-progress"
  serviceCommand+=" wildfly:dev -Dwildfly.debug=false -Djboss-as.home=target/server -Dwildfly.port=${managementPort}"
  serviceCommand+=" $(printf '%q' "-Dwildfly.serverArgs=$(IFS=,; echo "${serverArguments[*]}")")"
fi

createService "${serviceCommand}" \
  --environmentFile "${envFile}" \
  --description "${serviceName} (WildFly)" \
  --writtenBy "cosyses WildFly"
