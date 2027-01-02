#!/bin/bash -e

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Creates a Quarkus project (Java or Kotlin, Maven, with Quarkus REST, Qute, Hibernate Validator, Hibernate ORM with Panache,
PostgreSQL and H2) from code.quarkus.io in a directory, or takes over the Maven project the directory already has.
Writes its settings to config/application.properties, which Quarkus reads on its own, builds it and runs it as a
service. Java has to be installed (cosyses Java 25), Maven comes with the wrapper of the project (mvnw).

OPTIONS:
  --help              Show this message
  --appPath           Directory of the project
  --user              System user who owns the project and runs it, default: the owner of the directory, www-data if it
                      is root or the directory does not exist
  --mode              production (builds the application and runs it) or development (quarkus:dev, shows changed classes
                      and templates with the next request), default: production
  --hostName          Host name of the application, not used by Quarkus
  --port              HTTP port, default: 8080
  --databaseHost      Host of PostgreSQL 16 or newer, default: none (a new project uses H2 in its directory data)
  --databasePort      PostgreSQL port, default: 5432
  --databaseName      Database name, default: quarkus
  --databaseUser      Database user, default: quarkus
  --databasePassword  Database password
  --language          Language of a new project: java or kotlin, default: java
  --demo              Create a new project with a demo start page and a form (yes/no), default: no
  --serviceName       Name of the service, default: quarkus, "-" for no service
  --start             Start (or restart) the service now (yes/no), default: yes

Example: ${scriptFileName} --appPath /var/www/quarkus --databaseHost localhost --databasePassword secret
EOF
}

if [[ -z "${cosysesPath}" ]]; then
  >&2 echo "No cosyses path exported!"
  echo ""
  exit 1
fi

# Set by the version specific install.sh which sources this script
if [[ -z "${quarkusVersion}" ]] || [[ -z "${quarkusJavaVersions}" ]]; then
  >&2 echo "No Quarkus and Java versions specified!"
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
language=
demo=
serviceName=
start=
source "${cosysesPath}/prepare-parameters.sh"

frameworkName="quarkus"
frameworkPort="8080"
source "${cosysesPath}/Cosyses/framework.sh"
source "${cosysesPath}/Java/framework.sh"

requireJava "${quarkusJavaVersions%% *}"

if [[ -z "${language}" ]]; then
  language="java"
fi
if [[ "${language}" != "java" ]] && [[ "${language}" != "kotlin" ]]; then
  >&2 echo "Invalid value for language: ${language}, use java or kotlin"
  exit 1
fi

# The generator only knows some versions of Java, a new project gets the newest of them that is installed
for supportedVersion in ${quarkusJavaVersions}; do
  if [[ "${supportedVersion}" -le "${javaVersion}" ]]; then
    projectJavaVersion="${supportedVersion}"
  fi
done

starterUrl="https://code.quarkus.io/d?S=${quarkusVersion}&g=app&a=app&b=MAVEN&j=${projectJavaVersion}&nc=true"
languageExtensions=( hibernate-orm-panache )
if [[ "${language}" == "kotlin" ]]; then
  languageExtensions=( kotlin hibernate-orm-panache-kotlin )
fi
extensions=( rest-qute rest-jackson hibernate-validator "${languageExtensions[@]}" jdbc-postgresql jdbc-h2 )
for extension in "${extensions[@]}"; do
  starterUrl+="&e=${extension}"
done
if [[ -n "${quarkusGeneratorVersion}" ]]; then
  # code.quarkus.io only has supported versions. The plugin of an older one creates the same project, but needs a Maven,
  # which comes with a project of the newest version
  createCommand="curl -sSf -o newest.zip 'https://code.quarkus.io/d?g=newest&a=newest&b=MAVEN&nc=true' && jar xf newest.zip"
  createCommand+=" && chmod +x newest/mvnw && mkdir create && cd create"
  # Java takes the home from /etc/passwd, which www-data can not write to
  createCommand+=" && MAVEN_OPTS=$(printf '%q' "-Duser.home=${userHome}") ../newest/mvnw --batch-mode --quiet"
  createCommand+=" io.quarkus.platform:quarkus-maven-plugin:${quarkusGeneratorVersion}:create -DprojectGroupId=app -DprojectArtifactId=app"
  # Without them it takes the newest version
  createCommand+=" -DplatformGroupId=io.quarkus.platform -DplatformArtifactId=quarkus-bom -DplatformVersion=${quarkusGeneratorVersion}"
  createCommand+=" -DjavaVersion=${projectJavaVersion} -DnoCode -Dextensions=$(IFS=,; echo "${extensions[*]}") && cd .. && mv create/app project"
else
  # jar unpacks the archive, but not the right to execute mvnw
  createCommand="curl -sSf -o project.zip $(printf '%q' "${starterUrl}") && jar xf project.zip && mv app project"
fi
createCommand+=" && chmod +x project/mvnw"
createCommand+=" && cp -r $(printf '%q' "${cosysesPath}/Quarkus/project")/. project/"
createCommand+=" && printf '\n/config/application.properties\n/data/\n' >> project/.gitignore"
if [[ "${demo}" == "yes" ]] && [[ "${language}" == "kotlin" ]]; then
  # With the page and the settings of the demo in Java
  createCommand+=" && cp -r $(printf '%q' "${cosysesPath}/Quarkus/demo/src/main/resources")/. project/src/main/resources/"
  createCommand+=" && cp -r $(printf '%q' "${cosysesPath}/Quarkus/demo-kotlin")/. project/"
elif [[ "${demo}" == "yes" ]]; then
  createCommand+=" && cp -r $(printf '%q' "${cosysesPath}/Quarkus/demo")/. project/"
fi
createCommand+="$(projectChanges)"

cosyses \
  --applicationName Cosyses \
  --applicationScript create-project.sh \
  --appPath "${appPath}" \
  --projectFile pom.xml \
  --createCommand "${createCommand}" \
  --user "${user}"

# Escapes a value Quarkus shall not change. It replaces ${...}, and only in values with ${ a backslash escapes the next
# character. Older versions (quarkusEscapes="dollar") only know \$ as an escaped character, in all values
quarkusValue()
{
  if [[ "${quarkusEscapes}" == "dollar" ]]; then
    propertyValue "$(jq -rn --arg value "${1}" '$value | gsub("\\$"; "\\$")')"
    return
  fi
  propertyValue "$(jq -rn --arg value "${1}" '$value | if contains("${") then gsub("\\\\"; "\\\\") | gsub("\\$\\{"; "\\${") else . end')"
}

# Quarkus reads this file in its working directory, its values replace those in src/main/resources
createPropertiesFile
# The development server only listens on localhost otherwise
setEnvValue quarkus.http.host "0.0.0.0"
setEnvValue quarkus.http.port "${port}"
if [[ -n "${databaseHost}" ]]; then
  # The kind is built into the application, the other values are read when it starts
  setEnvValue quarkus.datasource.db-kind "postgresql"
  setEnvValue quarkus.datasource.jdbc.url "$(jdbcUrl)"
  setEnvValue quarkus.datasource.username "$(quarkusValue "${databaseUser}")"
  setEnvValue quarkus.datasource.password "$(quarkusValue "${databasePassword}")"
fi

waitForDatabase

if [[ "${mode}" == "production" ]]; then
  echo "Building project"
  runMaven -Dquarkus.analytics.disabled=true -DskipTests clean package

  jarFile="target/quarkus-app/quarkus-run.jar"
  if [[ ! -f "${appPath}/${jarFile}" ]]; then
    >&2 echo "The build wrote no application to: ${appPath}/${jarFile}"
    exit 1
  fi
  serviceCommand="exec java -jar ${jarFile}"
else
  # Downloads the dependencies now, so the service starts quickly and a project that does not compile is noticed here
  echo "Compiling project"
  runMaven -Dquarkus.analytics.disabled=true test-compile
  serviceCommand="MAVEN_OPTS=$(printf '%q' "-Duser.home=${userHome}") exec ./mvnw --batch-mode --no-transfer-progress"
  serviceCommand+=" quarkus:dev -Ddebug=false -Dquarkus.analytics.disabled=true -Dquarkus.test.continuous-testing=disabled"
fi

createService "${serviceCommand}" \
  --description "${serviceName} (Quarkus)" \
  --writtenBy "cosyses Quarkus"
