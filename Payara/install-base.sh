#!/bin/bash -e

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Creates a Jakarta EE project for Payara Micro (Java, Maven) in a directory, or takes over the Maven project the directory
already has, which needs the Maven wrapper (mvnw). Its build has to write one war file to target and Payara Micro to
target/server/payara-micro.jar, development mode needs the plugin payara-micro-maven-plugin. Production runs both from
.server. Writes the settings to .env, builds the project and runs it as a service. Java has to be installed (cosyses
Java 25), for a new project also Maven (cosyses Maven 3.9).

The variables in .env are exported to the server (the file is read by bash). A new project uses them in
src/main/webapp/WEB-INF/web.xml and pom.xml: HTTP_PORT, DATABASE_CLASS, DATABASE_JDBC_URL, DATABASE_USER and
DATABASE_PASSWORD.

OPTIONS:
  --help              Show this message
  --appPath           Directory of the project
  --user              System user who owns the project and runs it, default: the owner of the directory, www-data if it
                      is root or the directory does not exist
  --mode              production or development (payara-micro:dev, shows changed files), default: production
  --hostName          Host name of the application, not used by Payara
  --port              HTTP port, default: 8080
  --databaseHost      PostgreSQL host, default: none (a new project uses H2 in its directory data)
  --databasePort      PostgreSQL port, default: 5432
  --databaseName      Database name, default: payara
  --databaseUser      Database user, default: payara
  --databasePassword  Database password
  --demo              Create a new project with a demo start page and a form (yes/no), default: no
  --serviceName       Name of the service, default: payara, "-" for no service
  --start             Start (or restart) the service now (yes/no), default: yes

Example: ${scriptFileName} --appPath /var/www/payara --databaseHost localhost --databasePassword secret
EOF
}

if [[ -z "${cosysesPath}" ]]; then
  >&2 echo "No cosyses path exported!"
  echo ""
  exit 1
fi

# Set by the version specific install.sh which sources this script
if [[ -z "${payaraJavaVersion}" ]]; then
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

frameworkName="payara"
frameworkPort="8080"
source "${cosysesPath}/Cosyses/framework.sh"
source "${cosysesPath}/Java/framework.sh"

requireJava "${payaraJavaVersion}"

# Payara replaces ${...} in the values of variables, too, again and again, so nothing can protect it. It keeps names it
# does not know, which are those without a dot (Java properties) and without = (e.g. ENV=NAME). It fails with an
# incomplete or empty ${...}
checkPayaraValue()
{
  if jq -en --arg value "${2}" '$value | gsub("\\$\\{[A-Za-z0-9_-]+\\}"; "") | contains("${")' > /dev/null; then
    >&2 echo "Payara can not use a ${1} with \${ in it, except for simple names like \${name}"
    exit 1
  fi
}

if [[ -n "${databaseHost}" ]]; then
  checkPayaraValue "database user" "${databaseUser}"
  checkPayaraValue "database password" "${databasePassword}"
fi

createCommand="-"
if [[ ! -f "${appPath}/pom.xml" ]]; then
  if [[ ! -x "$(command -v mvn)" ]]; then
    >&2 echo "A new project needs Maven, install it first (cosyses Maven 3.9)"
    exit 1
  fi
  createCommand="mkdir project && cp -r $(printf '%q' "${cosysesPath}/Payara/project")/. project/"
  if [[ "${demo}" == "yes" ]]; then
    createCommand+=" && rm project/src/main/webapp/index.html"
    createCommand+=" && cp -r $(printf '%q' "${cosysesPath}/Payara/demo")/. project/"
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

createEnvFile
setEnvValue HTTP_PORT "${port}"
if [[ -n "${databaseHost}" ]]; then
  setEnvValue DATABASE_CLASS "org.postgresql.ds.PGSimpleDataSource"
  setEnvValue DATABASE_JDBC_URL "$(quotedValue "$(jdbcUrl)")"
  setEnvValue DATABASE_USER "$(quotedValue "${databaseUser}")"
  setEnvValue DATABASE_PASSWORD "$(quotedValue "${databasePassword}")"
elif ! hasEnvValue DATABASE_JDBC_URL; then
  setEnvValue DATABASE_CLASS "org.h2.jdbcx.JdbcDataSource"
  setEnvValue DATABASE_JDBC_URL "$(quotedValue "jdbc:h2:file:${appPath}/data/app")"
  # Only for the file in the project, Payara needs values
  setEnvValue DATABASE_USER "sa"
  setEnvValue DATABASE_PASSWORD "sa"
fi

waitForDatabase

echo "Building project"
runMaven -DskipTests clean package

if [[ "${mode}" == "production" ]]; then
  if [[ ! -f "${appPath}/target/server/payara-micro.jar" ]]; then
    >&2 echo "The build wrote no server to: ${appPath}/target/server/payara-micro.jar, copy fish.payara.extras:payara-micro there with maven-dependency-plugin"
    exit 1
  fi
  mapfile -t warFiles < <(find "${appPath}/target" -maxdepth 1 -type f -name "*.war")
  if [[ "${#warFiles[@]}" != 1 ]]; then
    >&2 echo "The build has to write one war file to: ${appPath}/target, but wrote: ${#warFiles[@]}"
    exit 1
  fi
  runInApp cp "${warFiles[0]}" target/server/app.war
  replaceServer target/server
  # Payara would unpack itself to /tmp, where the system deletes old files
  serviceCommand="exec java -jar .server/payara-micro.jar --rootDir .server/runtime --deploy .server/app.war"
  serviceCommand+=" --contextroot / --port $(printf '%q' "${port}") --nocluster"
else
  # Only loads the plugin, the service would start with a long download otherwise
  runMaven payara-micro:dev -Dpayara.skip=true
  # Live reload would start a browser on the server
  serviceCommand="MAVEN_OPTS=$(printf '%q' "-Duser.home=${userHome}") exec ./mvnw --batch-mode --no-transfer-progress"
  serviceCommand+=" payara-micro:dev -Dpayara.live.reload=false"
fi

createService "${serviceCommand}" \
  --environmentFile "${envFile}" \
  --description "${serviceName} (Payara)" \
  --writtenBy "cosyses Payara"
