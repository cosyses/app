#!/bin/bash -e

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Creates a project for the Spring Framework without Spring Boot (Java, Maven, with Spring MVC, JSP pages, JdbcClient and
Validation) in a directory, or takes over the Maven project the directory already has, which needs the Maven wrapper
(mvnw). Its build has to write one war file to target and to unpack Tomcat to target/server. The routine moves Tomcat to
.server, where it only runs this application. Writes the settings to .env, builds the project and runs it as a service.
Java has to be installed (cosyses Java 25), for a new project also Maven (cosyses Maven 3.9).

The variables in .env are exported to Tomcat (the file is read by bash). A new project uses them in
src/main/java/app/AppConfig.java: DATABASE_DRIVER, DATABASE_JDBC_URL, DATABASE_USER and DATABASE_PASSWORD.

OPTIONS:
  --help              Show this message
  --appPath           Directory of the project
  --user              System user who owns the project and runs it, default: the owner of the directory, www-data if it
                      is root or the directory does not exist
  --mode              production (runs the war file) or development (runs the files of the project: changed pages are
                      shown at once, changed classes after "./mvnw compile"), default: production
  --hostName          Host name of the application, not used by Tomcat
  --port              HTTP port, default: 8080
  --databaseHost      PostgreSQL host, default: none (a new project uses H2 in its directory data)
  --databasePort      PostgreSQL port, default: 5432
  --databaseName      Database name, default: springframework
  --databaseUser      Database user, default: springframework
  --databasePassword  Database password
  --demo              Create a new project with a demo start page and a form (yes/no), default: no
  --serviceName       Name of the service, default: springframework, "-" for no service
  --start             Start (or restart) the service now (yes/no), default: yes

Example: ${scriptFileName} --appPath /var/www/springframework --databaseHost localhost --databasePassword secret
EOF
}

if [[ -z "${cosysesPath}" ]]; then
  >&2 echo "No cosyses path exported!"
  echo ""
  exit 1
fi

# Set by the version specific install.sh which sources this script
if [[ -z "${springFrameworkJavaVersion}" ]]; then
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

frameworkName="springframework"
frameworkPort="8080"
source "${cosysesPath}/Cosyses/framework.sh"
source "${cosysesPath}/Java/framework.sh"

requireJava "${springFrameworkJavaVersion}"

createCommand="-"
if [[ ! -f "${appPath}/pom.xml" ]]; then
  if [[ ! -x "$(command -v mvn)" ]]; then
    >&2 echo "A new project needs Maven, install it first (cosyses Maven 3.9)"
    exit 1
  fi
  createCommand="mkdir project && cp -r $(printf '%q' "${cosysesPath}/SpringFramework/project")/. project/"
  if [[ "${demo}" == "yes" ]]; then
    createCommand+=" && rm project/src/main/webapp/index.html"
    createCommand+=" && cp -r $(printf '%q' "${cosysesPath}/SpringFramework/demo")/. project/"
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
if [[ -n "${databaseHost}" ]]; then
  setEnvValue DATABASE_DRIVER "org.postgresql.Driver"
  setEnvValue DATABASE_JDBC_URL "$(quotedValue "$(jdbcUrl)")"
  setEnvValue DATABASE_USER "$(quotedValue "${databaseUser}")"
  setEnvValue DATABASE_PASSWORD "$(quotedValue "${databasePassword}")"
elif ! hasEnvValue DATABASE_JDBC_URL; then
  setEnvValue DATABASE_JDBC_URL "$(quotedValue "jdbc:h2:file:${appPath}/data/app")"
fi

waitForDatabase

echo "Building project"
runMaven -DskipTests clean package

catalinaScript=$(find "${appPath}/target/server" -path "*/bin/catalina.sh" 2>/dev/null | head -n 1)
if [[ -z "${catalinaScript}" ]]; then
  >&2 echo "The build wrote no Tomcat to: ${appPath}/target/server, unpack org.apache.tomcat:tomcat (tar.gz) there with maven-dependency-plugin"
  exit 1
fi
tomcatPath="${catalinaScript%/bin/catalina.sh}"

mapfile -t warFiles < <(find "${appPath}/target" -maxdepth 1 -type f -name "*.war")
if [[ "${#warFiles[@]}" != 1 ]]; then
  >&2 echo "The build has to write one war file to: ${appPath}/target, but wrote: ${#warFiles[@]}"
  exit 1
fi

# Without the applications of Tomcat and without its port for the shutdown, which several servers could not share
runInApp find "${tomcatPath}/webapps" -mindepth 1 -delete
runInApp sed -i -E \
  -e 's/<Server port="[0-9-]+"/<Server port="-1"/' \
  -e "s/<Connector port=\"[0-9]+\" protocol=\"HTTP\/1.1\"/<Connector port=\"${port}\" protocol=\"HTTP\/1.1\"/" \
  "${tomcatPath}/conf/server.xml"

if [[ "${mode}" == "production" ]]; then
  runInApp cp "${warFiles[0]}" "${tomcatPath}/webapps/ROOT.war"
else
  # The pages and classes of the project itself, with the libraries the build collected
  runInApp mkdir -p "${tomcatPath}/conf/Catalina/localhost"
  jq -rn --arg appPath "${appPath}" --arg warPath "${warFiles[0]%.war}" '
    "<Context docBase=\"\($appPath | @html)/src/main/webapp\" reloadable=\"true\">",
    "  <Resources>",
    "    <PreResources className=\"org.apache.catalina.webresources.DirResourceSet\" base=\"\($appPath | @html)/target/classes\" webAppMount=\"/WEB-INF/classes\"/>",
    "    <PostResources className=\"org.apache.catalina.webresources.DirResourceSet\" base=\"\($warPath | @html)/WEB-INF/lib\" webAppMount=\"/WEB-INF/lib\"/>",
    "  </Resources>",
    "</Context>"' | runInApp tee "${tomcatPath}/conf/Catalina/localhost/ROOT.xml" > /dev/null
fi

replaceServer "${tomcatPath}"

createService "exec .server/bin/catalina.sh run" \
  --environmentFile "${envFile}" \
  --description "${serviceName} (Spring Framework)" \
  --writtenBy "cosyses SpringFramework"
