#!/bin/bash -e

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Creates a Spring Boot project (Java, Maven, with Spring MVC, Thymeleaf, Validation, Spring Data JPA, PostgreSQL and H2)
from start.spring.io in a directory, or takes over the Maven project the directory already has. Writes its settings to
config/application.properties, which Spring Boot reads on its own, builds it and runs it as a service. Java has to be
installed (cosyses Java 25), Maven comes with the wrapper of the project (mvnw).

OPTIONS:
  --help              Show this message
  --appPath           Directory of the project
  --user              System user who owns the project and runs it, default: the owner of the directory, www-data if it
                      is root or the directory does not exist
  --mode              production (builds the jar and runs it) or development (runs the classes with the developer tools:
                      changed templates are shown at once, changed classes after "./mvnw compile"), default: production
  --hostName          Host name of the application, not used by Spring Boot
  --port              HTTP port, default: 8080
  --databaseHost      PostgreSQL host, default: none (a new project uses H2 in its directory data)
  --databasePort      PostgreSQL port, default: 5432
  --databaseName      Database name, default: springboot
  --databaseUser      Database user, default: springboot
  --databasePassword  Database password
  --demo              Create a new project with a demo start page and a form (yes/no), default: no
  --serviceName       Name of the service, default: springboot, "-" for no service
  --start             Start (or restart) the service now (yes/no), default: yes

Example: ${scriptFileName} --appPath /var/www/springboot --databaseHost localhost --databasePassword secret
EOF
}

if [[ -z "${cosysesPath}" ]]; then
  >&2 echo "No cosyses path exported!"
  echo ""
  exit 1
fi

# Set by the version specific install.sh which sources this script
if [[ -z "${springBootVersion}" ]] || [[ -z "${springBootJavaVersion}" ]]; then
  >&2 echo "No Spring Boot and Java version specified!"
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

frameworkName="springboot"
frameworkPort="8080"
source "${cosysesPath}/Cosyses/framework.sh"

javaVersion=$(java -XshowSettings:properties -version 2>&1 | grep -oP 'java\.specification\.version = \K[0-9]+' || true)
if [[ -z "${javaVersion}" ]] || [[ "${javaVersion}" -lt "${springBootJavaVersion}" ]]; then
  >&2 echo "Spring Boot ${springBootVersion} needs Java ${springBootJavaVersion} or newer, install it first (e.g. cosyses Java 25)"
  exit 1
fi

createCommand="-"
if [[ ! -f "${appPath}/pom.xml" ]]; then
  # The latest patch release
  bootVersion=$(curl -sf https://repo.maven.apache.org/maven2/org/springframework/boot/spring-boot/maven-metadata.xml | grep -oP "<version>\K${springBootVersion//./\\.}\.[0-9]+(?=</version>)" | sort -V | tail -n 1 || true)
  if [[ -z "${bootVersion}" ]]; then
    >&2 echo "No release of Spring Boot ${springBootVersion} found!"
    exit 1
  fi

  starterUrl="https://start.spring.io/starter.tgz?type=maven-project&language=java&javaVersion=${javaVersion}"
  if [[ -z "${springBootProjectSuffix}" ]]; then
    starterUrl+="&bootVersion=${bootVersion}"
  fi
  starterUrl+="&groupId=app&artifactId=app&name=app&packageName=app&dependencies=web,thymeleaf,validation,data-jpa,postgresql,h2,devtools"
  createCommand="set -o pipefail; mkdir project"
  createCommand+=" && curl -sSf $(printf '%q' "${starterUrl}") | tar -xz --warning=no-timestamp --warning=no-unknown-keyword -C project"
  createCommand+=" && cp -r $(printf '%q' "${cosysesPath}/SpringBoot/project")/. project/"
  if [[ -n "${springBootProjectSuffix}" ]]; then
    createCommand+=" && sed -E $(printf '%q' "/<artifactId>spring-boot-starter-parent</{n;s,>[^<]+<,>${bootVersion}<,}") $(printf '%q' "${cosysesPath}/SpringBoot/project-${springBootProjectSuffix}/pom.xml") > project/pom.xml"
  fi
  createCommand+=" && printf '\n/config/application.properties\n/data/\n' >> project/.gitignore"
  if [[ "${demo}" == "yes" ]]; then
    createCommand+=" && cp -r $(printf '%q' "${cosysesPath}/SpringBoot/demo")/. project/"
  fi
fi

cosyses \
  --applicationName Cosyses \
  --applicationScript create-project.sh \
  --appPath "${appPath}" \
  --projectFile pom.xml \
  --createCommand "${createCommand}" \
  --user "${user}"

# Escapes a value for a properties file: the backslash, and ${ which Spring would replace
propertyValue()
{
  jq -rn --arg value "${1}" '$value | gsub("\\\\"; "\\\\") | gsub("\\$\\{"; "\\\\${")'
}

# Spring Boot reads this file in its working directory, its values replace those in src/main/resources
envFile="${appPath}/config/application.properties"
if [[ ! -d "${appPath}/config" ]]; then
  install -d -o "${user}" -g "$(id -gn "${user}")" "${appPath}/config"
fi
createEnvFile
setEnvValue server.port "${port}"
if [[ -n "${databaseHost}" ]]; then
  # User and password not in the URL, because the URL appears in the log
  setEnvValue spring.datasource.url "jdbc:postgresql://${databaseHost}:${databasePort}/$(jq -rn --arg name "${databaseName}" '$name | @uri')"
  setEnvValue spring.datasource.username "$(propertyValue "${databaseUser}")"
  setEnvValue spring.datasource.password "$(propertyValue "${databasePassword}")"
fi

waitForDatabase

# Java takes the home from /etc/passwd, which www-data can not write to
mavenOptions="-Duser.home=${userHome}"

if [[ "${mode}" == "production" ]]; then
  echo "Building project"
  runInApp env MAVEN_OPTS="${mavenOptions}" ./mvnw --batch-mode --no-transfer-progress -DskipTests clean package

  jarFile=$(find "${appPath}/target" -maxdepth 1 -name "*.jar" ! -name "*-sources.jar" ! -name "*-javadoc.jar" -printf '%f\n' | head -n 1)
  if [[ -z "${jarFile}" ]]; then
    >&2 echo "The build wrote no jar file to: ${appPath}/target"
    exit 1
  fi
  serviceCommand="exec java -jar $(printf '%q' "target/${jarFile}")"
else
  # Downloads the dependencies now, so the service starts quickly and a project that does not compile is noticed here
  echo "Compiling project"
  runInApp env MAVEN_OPTS="${mavenOptions}" ./mvnw --batch-mode --no-transfer-progress test-compile
  serviceCommand="MAVEN_OPTS=$(printf '%q' "${mavenOptions}") exec ./mvnw --batch-mode --no-transfer-progress spring-boot:run -Dspring-boot.run.addResources=true"
fi

createService "${serviceCommand}" \
  --description "${serviceName} (Spring Boot)" \
  --writtenBy "cosyses SpringBoot"
