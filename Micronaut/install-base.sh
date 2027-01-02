#!/bin/bash -e

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Creates a Micronaut project (Java with Maven or Kotlin with Gradle, with the Netty server, Thymeleaf, Validation,
Micronaut Data JDBC, or JPA in the demo, PostgreSQL and H2) from launch.micronaut.io in a directory, or takes over the
Maven or Gradle project the directory already has. Writes its settings to config/application.properties, builds it and
runs it as a service with this file as additional configuration. Java has to be installed (cosyses Java 25), Maven and
Gradle come with the wrapper of the project (mvnw, gradlew).

OPTIONS:
  --help              Show this message
  --appPath           Directory of the project
  --user              System user who owns the project and runs it, default: the owner of the directory, www-data if it
                      is root or the directory does not exist
  --mode              production (builds the jar and runs it) or development (mn:run or gradlew run --continuous, compiles
                      changed files and starts the application again), default: production
  --hostName          Host name of the application, several separated by comma. Only used for names that end with
                      .localhost, whose forms Micronaut refuses otherwise
  --port              HTTP port, default: 8080
  --databaseHost      PostgreSQL host, default: none (a new project uses H2 in its directory data)
  --databasePort      PostgreSQL port, default: 5432
  --databaseName      Database name, default: micronaut
  --databaseUser      Database user, default: micronaut
  --databasePassword  Database password
  --language          Language of a new project: java or kotlin, default: java
  --demo              Create a new project with a demo start page and a form (yes/no), default: no
  --serviceName       Name of the service, default: micronaut, "-" for no service
  --start             Start (or restart) the service now (yes/no), default: yes

Example: ${scriptFileName} --appPath /var/www/micronaut --databaseHost localhost --databasePassword secret
EOF
}

if [[ -z "${cosysesPath}" ]]; then
  >&2 echo "No cosyses path exported!"
  echo ""
  exit 1
fi

# Set by the version specific install.sh which sources this script
if [[ -z "${micronautVersion}" ]] || [[ -z "${micronautJavaVersion}" ]]; then
  >&2 echo "No Micronaut and Java version specified!"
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

frameworkName="micronaut"
frameworkPort="8080"
source "${cosysesPath}/Cosyses/framework.sh"
source "${cosysesPath}/Java/framework.sh"

requireJava "${micronautJavaVersion}"

if [[ -z "${language}" ]]; then
  language="java"
fi
if [[ "${language}" != "java" ]] && [[ "${language}" != "kotlin" ]]; then
  >&2 echo "Invalid value for language: ${language}, use java or kotlin"
  exit 1
fi

# The build tool of an existing project, a new one gets Gradle for Kotlin, because the generator offers no other
projectFile=
for existingFile in pom.xml settings.gradle.kts settings.gradle; do
  if [[ -z "${projectFile}" ]] && [[ -f "${appPath}/${existingFile}" ]]; then
    projectFile="${existingFile}"
  fi
done

createCommand="-"
if [[ -z "${projectFile}" ]]; then
  projectFile="pom.xml"
  buildTool="MAVEN"
  if [[ "${language}" == "kotlin" ]]; then
    projectFile="settings.gradle.kts"
    buildTool="GRADLE_KOTLIN"
  fi

  # The latest patch release, the generator only creates projects for its own version
  platformVersion=$(curl -sf https://repo.maven.apache.org/maven2/io/micronaut/platform/micronaut-platform/maven-metadata.xml | grep -oP "<version>\K${micronautVersion//./\\.}\.[0-9]+(?=</version>)" | sort -V | tail -n 1 || true)
  if [[ -z "${platformVersion}" ]]; then
    >&2 echo "No release of Micronaut ${micronautVersion} found!"
    exit 1
  fi

  starterUrl="https://launch.micronaut.io/create/default/app.app?lang=${language^^}&build=${buildTool}&test=JUNIT&javaVersion=JDK_${micronautJavaVersion}"
  # An application with JPA does not start without entities, which only the demo has
  dataFeature="data-jdbc"
  if [[ "${demo}" == "yes" ]]; then
    dataFeature="data-jpa"
  fi
  # The generator refuses two databases, H2 is added below
  for feature in views-thymeleaf "${dataFeature}" postgres validation; do
    starterUrl+="&features=${feature}"
  done
  h2="    <dependency>\\n      <groupId>com.h2database</groupId>\\n      <artifactId>h2</artifactId>\\n      <scope>runtime</scope>\\n    </dependency>\\n"
  # Test resources would start databases with Docker
  pomChanges="s,(<micronaut\\.version>)[^<]+,\\1${platformVersion},"
  pomChanges+=";/<artifactId>micronaut-parent</{n;s,(<version>)[^<]+,\\1${platformVersion},}"
  pomChanges+=";s,(<micronaut\\.test\\.resources\\.enabled>)true,\\1false,"
  pomChanges+=";s,^  </dependencies>,${h2}\\n&,"
  # The same for Gradle, where test resources are a plugin with two blocks of settings
  gradleChanges='/^ *id\("io\.micronaut\.test-resources"\)/d'
  gradleChanges+=';/^    testResources \{/,/^    \}/d'
  gradleChanges+=';/^tasks\.withType<io\.micronaut\.gradle\.testresources\./,/^\}/d'
  gradleChanges+=';s,^( *)runtimeOnly\("org\.postgresql:postgresql"\),&\n\1runtimeOnly("com.h2database:h2"),'

  if [[ -n "${micronautGeneratorVersion}" ]]; then
    createCommand="$(downloadGenerator "https://github.com/micronaut-projects/micronaut-starter/releases/download/v${micronautGeneratorVersion}/micronaut-cli-${micronautGeneratorVersion}.zip" "${micronautGeneratorChecksum}")"
    createCommand+=" && java -cp 'micronaut-cli-${micronautGeneratorVersion}/lib/*' io.micronaut.starter.cli.MicronautStarter create-app app.app"
    createCommand+=" --lang ${language} --build ${buildTool,,} --test junit --jdk ${micronautJavaVersion}"
    createCommand+=" --features views-thymeleaf,${dataFeature},postgres,validation && mv app project"
  else
    # jar unpacks the archive, but not the right to execute the wrapper
    createCommand="curl -sSf -o project.zip $(printf '%q' "${starterUrl}") && jar xf project.zip && mv app project"
  fi
  if [[ "${buildTool}" == "MAVEN" ]]; then
    createCommand+=" && chmod +x project/mvnw"
    createCommand+=" && sed -i -E $(printf '%q' "${pomChanges}") project/pom.xml"
  else
    createCommand+=" && chmod +x project/gradlew"
    createCommand+=" && sed -i -E $(printf '%q' "${gradleChanges}") project/build.gradle.kts"
    createCommand+=" && sed -i -E $(printf '%q' "s,^micronautVersion=.*,micronautVersion=${platformVersion},") project/gradle.properties"
  fi
  createCommand+=" && cp -r $(printf '%q' "${cosysesPath}/Micronaut/project")/. project/"
  createCommand+=" && printf '\n/config/application.properties\n/data/\n' >> project/.gitignore"
  if [[ "${demo}" == "yes" ]] && [[ "${language}" == "kotlin" ]]; then
    # With the page and the settings of the demo in Java
    createCommand+=" && cp -r $(printf '%q' "${cosysesPath}/Micronaut/demo/src/main/resources")/. project/src/main/resources/"
    createCommand+=" && cp -r $(printf '%q' "${cosysesPath}/Micronaut/demo-kotlin")/. project/"
  elif [[ "${demo}" == "yes" ]]; then
    createCommand+=" && cp -r $(printf '%q' "${cosysesPath}/Micronaut/demo")/. project/"
  fi
  createCommand+="$(projectChanges)"
fi

cosyses \
  --applicationName Cosyses \
  --applicationScript create-project.sh \
  --appPath "${appPath}" \
  --projectFile "${projectFile}" \
  --createCommand "${createCommand}" \
  --user "${user}"

# Escapes a value Micronaut shall not change. It replaces ${...} and has no escape character for it, so the $ comes from
# the default value of a placeholder that does not exist
micronautValue()
{
  propertyValue "$(jq -rn --arg value "${1}" '$value | gsub("\\$\\{"; "${cosyses.none:$}{")')"
}

createPropertiesFile
setEnvValue micronaut.server.port "${port}"
# The directory of H2 in a new project. With the whole path, because mn:run starts the application in the directory target,
# which a build empties
setEnvValue app.data "$(micronautValue "${appPath}/data")"
# Micronaut protects local addresses from pages of other sites, but takes a page at name.localhost for another site, too.
# So forms and scripts of the application itself are allowed, the protection stays for all others
localNames=$(tr ',' '\n' <<< "${hostName}" | grep -E '^[A-Za-z0-9.-]+\.localhost$' | sed 's/\./[.]/g' | paste -sd '|' || true)
if [[ -n "${localNames}" ]]; then
  setEnvValue micronaut.server.cors.enabled "true"
  setEnvValue micronaut.server.cors.configurations.local.allowed-origins-regex "^https?://(${localNames})(:[0-9]+)?\$"
fi
if [[ -n "${databaseHost}" ]]; then
  setEnvValue datasources.default.url "$(jdbcUrl)"
  setEnvValue datasources.default.driver-class-name "org.postgresql.Driver"
  setEnvValue datasources.default.dialect "POSTGRES"
  setEnvValue datasources.default.username "$(micronautValue "${databaseUser}")"
  setEnvValue datasources.default.password "$(micronautValue "${databasePassword}")"
fi

waitForDatabase

# The values in this file replace those in src/main/resources. With the whole path, because mn:run starts the application
# in another directory
serviceCommand="export MICRONAUT_CONFIG_FILES=$(printf '%q' "${envFile}");"
if [[ "${projectFile}" != "pom.xml" ]]; then
  echo "Building project"
  buildWithGradle
  if [[ "${mode}" == "production" ]]; then
    serviceCommand+=" exec $(printf '%q' "${startScript}")"
  else
    serviceCommand+=" export GRADLE_USER_HOME=$(printf '%q' "${gradleHome}");"
    serviceCommand+=" exec ${gradleCommand} --no-daemon ${gradleOptions} run --continuous"
  fi
elif [[ "${mode}" == "production" ]]; then
  echo "Building project"
  runMaven -DskipTests clean package

  jarFile=$(find "${appPath}/target" -maxdepth 1 -name "*.jar" ! -name "original-*.jar" ! -name "*-sources.jar" ! -name "*-javadoc.jar" -printf '%f\n' | head -n 1)
  if [[ -z "${jarFile}" ]]; then
    >&2 echo "The build wrote no jar file to: ${appPath}/target"
    exit 1
  fi
  serviceCommand+=" exec java -jar $(printf '%q' "target/${jarFile}")"
else
  # Downloads the dependencies now, so the service starts quickly and a project that does not compile is noticed here
  echo "Compiling project"
  runMaven test-compile
  serviceCommand+=" MAVEN_OPTS=$(printf '%q' "-Duser.home=${userHome}") exec ./mvnw --batch-mode --no-transfer-progress mn:run"
fi

createService "${serviceCommand}" \
  --description "${serviceName} (Micronaut)" \
  --writtenBy "cosyses Micronaut"
