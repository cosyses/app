#!/bin/bash -e

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Installs a Magnolia CMS instance (community edition) as web application of a Tomcat, which is installed with
Cosyses first if there is none at /opt/<tomcatServiceName>. The repositories, logs and keys are kept in the data
path, outside the web application, so the instance keeps its content when it is installed again. Modules are
installed automatically on the first start (magnolia.update.auto).

OPTIONS:
  --help               Show this message
  --instance           Instance type (author/public), default: author
  --webapp             Web application (demo: community webapp with the travel demo, community: plain community
                       webapp), default: demo
  --contextPath        Context path (name of the web application in Tomcat), default: magnoliaAuthor or magnoliaPublic
  --dataPath           Path of the repositories, logs and keys, default: /var/lib/magnolia/<contextPath>
  --tomcatServiceName  Name of the Tomcat service (installation in /opt/<name>), default: tomcat
  --port               HTTP port of Tomcat, default: 8080
  --heapSize           Maximum heap size of the JVM, default: 2g
  --databaseType       Database of the repositories (h2/mysql), default: h2
  --databaseHost       Database host (mysql), default: localhost
  --databasePort       Database port (mysql), default: 3306
  --databaseName       Database name (mysql), the database has to exist
  --databaseUser       Database user (mysql)
  --databasePassword   Database password (mysql)
  --publicUrl          URL of the public instance the author instance publishes to,
                       default: http://localhost:<port>/magnoliaPublic
  --superuserPassword  Password of the user superuser, set on the first start instead of the interactive admin setup,
                       default: superuser
  --resourcesPath      Path of the light modules (magnolia.resources.dir), e.g. a directory mounted from a project,
                       default: the one of the web application
  --bootstrapPath      Path of content files (*.yaml, *.xml exports) that are imported on the first start, when the
                       repositories are still empty, e.g. website.home.yaml, default: none
  --logsPath           Path of the logs of Magnolia, e.g. a directory mounted from a project; with a path of its own,
                       Tomcat writes all files readable for every user (umask 0022 instead of 0027),
                       default: <dataPath>/logs
  --libPath            Path of additional jar files (e.g. the modules of a project), added to WEB-INF/lib of the web
                       application by Tomcat without copying them, changes need a restart, default: none
  --develop            Development mode of Magnolia (magnolia.develop), e.g. templates without cache (yes/no),
                       default: no
  --debugPort          Port of the Java debugger (JDWP) of Tomcat, e.g. 5005 for remote debugging from an IDE,
                       default: none (no debugger)
  --start              Start Tomcat and wait until Magnolia is installed and answers (yes/no), default: no
  --startTimeout       Seconds to wait for Magnolia, default: 1800
  --prepare            Only install Tomcat and download the web application into the cache (/var/cache/magnolia),
                       e.g. for an image, without deploying it (yes/no), default: no

The downloaded web application is kept in /var/cache/magnolia and used again by later installations.

Example: ${scriptFileName} --instance author --databaseType mysql --databaseHost database --databaseName magnolia_author --databaseUser magnolia --databasePassword magnolia --publicUrl http://public:8080/magnoliaPublic --start yes
EOF
}

if [[ -z "${cosysesPath}" ]]; then
  >&2 echo "No cosyses path exported!"
  echo ""
  exit 1
fi

instance=
webapp=
contextPath=
dataPath=
tomcatServiceName=
port=
heapSize=
databaseType=
databaseHost=
databasePort=
databaseName=
databaseUser=
databasePassword=
publicUrl=
superuserPassword=
resourcesPath=
bootstrapPath=
logsPath=
libPath=
develop=
debugPort=
start=
startTimeout=
prepare=
source "${cosysesPath}/prepare-parameters.sh"

if [[ -z "${instance}" ]]; then
  instance="author"
fi

if [[ "${instance}" != "author" ]] && [[ "${instance}" != "public" ]]; then
  >&2 echo "Invalid instance: ${instance}, use author or public"
  exit 1
fi

if [[ -z "${webapp}" ]]; then
  webapp="demo"
fi

if [[ -z "${contextPath}" ]]; then
  if [[ "${instance}" == "author" ]]; then
    contextPath="magnoliaAuthor"
  else
    contextPath="magnoliaPublic"
  fi
fi

if [[ -z "${dataPath}" ]]; then
  dataPath="/var/lib/magnolia/${contextPath}"
fi

if [[ -z "${tomcatServiceName}" ]]; then
  tomcatServiceName="tomcat"
fi

if [[ -z "${port}" ]]; then
  port="8080"
fi

if [[ -z "${heapSize}" ]]; then
  heapSize="2g"
fi

if [[ -z "${databaseType}" ]]; then
  databaseType="h2"
fi

if [[ "${databaseType}" == "mysql" ]]; then
  if [[ -z "${databaseHost}" ]]; then
    databaseHost="localhost"
  fi
  if [[ -z "${databasePort}" ]]; then
    databasePort="3306"
  fi
  if [[ -z "${databaseName}" ]]; then
    >&2 echo "No database name specified!"
    exit 1
  fi
  if [[ -z "${databaseUser}" ]]; then
    >&2 echo "No database user specified!"
    exit 1
  fi
  if [[ -z "${databasePassword}" ]]; then
    >&2 echo "No database password specified!"
    exit 1
  fi
elif [[ "${databaseType}" != "h2" ]]; then
  >&2 echo "Invalid database type: ${databaseType}, use h2 or mysql"
  exit 1
fi

if [[ -z "${publicUrl}" ]]; then
  publicUrl="http://localhost:${port}/magnoliaPublic"
fi

if [[ -z "${superuserPassword}" ]]; then
  superuserPassword="superuser"
fi

if [[ -n "${bootstrapPath}" ]] && [[ ! -d "${bootstrapPath}" ]]; then
  >&2 echo "Bootstrap path not found: ${bootstrapPath}"
  exit 1
fi

if [[ -z "${logsPath}" ]]; then
  logsPath="${dataPath}/logs"
  logsReadable="no"
else
  logsReadable="yes"
fi

if [[ -n "${libPath}" ]] && [[ ! -d "${libPath}" ]]; then
  >&2 echo "Library path not found: ${libPath}"
  exit 1
fi

if [[ -z "${develop}" ]]; then
  develop="no"
fi

if [[ "${develop}" != "yes" ]] && [[ "${develop}" != "no" ]]; then
  >&2 echo "Invalid value for develop: ${develop}, use yes or no"
  exit 1
fi

if [[ -n "${debugPort}" ]] && [[ ! "${debugPort}" =~ ^[0-9]+$ ]]; then
  >&2 echo "Invalid debug port: ${debugPort}"
  exit 1
fi

if [[ -z "${start}" ]]; then
  start="no"
fi

if [[ -z "${startTimeout}" ]]; then
  startTimeout="1800"
fi

if [[ -z "${prepare}" ]]; then
  prepare="no"
fi

# Set by the version specific install.sh which sources this script
if [[ -z "${magnoliaVersion}" ]]; then
  >&2 echo "No Magnolia version specified!"
  echo ""
  exit 1
fi

if [[ -z "${magnoliaTomcatVersion}" ]]; then
  >&2 echo "No Tomcat version for Magnolia specified!"
  echo ""
  exit 1
fi

if [[ -z "${magnoliaMysqlConnectorVersion}" ]]; then
  >&2 echo "No MySQL Connector/J version for Magnolia specified!"
  echo ""
  exit 1
fi

case "${webapp}" in
  demo)
    webappUrl="https://nexus.magnolia-cms.com/repository/public/info/magnolia/demo/travel-demo-community-webapp/${magnoliaVersion}/travel-demo-community-webapp-${magnoliaVersion}.war"
    ;;
  community)
    webappUrl="https://nexus.magnolia-cms.com/repository/public/info/magnolia/bundle/magnolia-community-webapp/${magnoliaVersion}/magnolia-community-webapp-${magnoliaVersion}.war"
    ;;
  *)
    >&2 echo "Invalid webapp: ${webapp}, use demo or community"
    exit 1
    ;;
esac

tomcatPath="/opt/${tomcatServiceName}"

if [[ ! -d "${tomcatPath}" ]]; then
  cosyses Tomcat "${magnoliaTomcatVersion}" \
    --serviceName "${tomcatServiceName}" \
    --port "${port}" \
    --heapSize "${heapSize}"
fi

tomcatUser=$(stat -c %U "${tomcatPath}")

# Tomcat may have been installed before, e.g. in an image
if [[ -f "${tomcatPath}/bin/setenv.sh" ]] && ! grep -q -- "-Xmx${heapSize} " "${tomcatPath}/bin/setenv.sh"; then
  echo "Setting heap size to: ${heapSize}"
  sed -i -E "s/-Xmx[^ \"]+/-Xmx${heapSize}/" "${tomcatPath}/bin/setenv.sh"
fi

# The debugger is an option of the whole Tomcat, an earlier one is replaced or removed
if [[ -f "${tomcatPath}/bin/setenv.sh" ]]; then
  sed -i -E "s/ ?-agentlib:jdwp=[^ \"]+//" "${tomcatPath}/bin/setenv.sh"
  if [[ -n "${debugPort}" ]]; then
    echo "Enabling the Java debugger on port: ${debugPort}"
    sed -i -E "s/^CATALINA_OPTS=\"/CATALINA_OPTS=\"-agentlib:jdwp=transport=dt_socket,server=y,suspend=n,address=*:${debugPort} /" \
      "${tomcatPath}/bin/setenv.sh"
  fi

  # Logs in a path of their own are read by others, e.g. on the host when the path is mounted from a project
  sed -i '/^UMASK=/d' "${tomcatPath}/bin/setenv.sh"
  if [[ "${logsReadable}" == "yes" ]]; then
    echo "Writing files readable for every user (umask 0022)"
    echo 'UMASK="0022"' >> "${tomcatPath}/bin/setenv.sh"
  fi
fi

install-package ca-certificates
install-package wget
install-package curl
install-package unzip

# Query characters the Admincentral uses, as in the Tomcat bundle of Magnolia
if ! grep -q 'relaxedQueryChars=' "${tomcatPath}/conf/server.xml"; then
  echo "Allowing the query characters []| in: ${tomcatPath}/conf/server.xml"
  sed -i -E "s/<Connector port=\"([0-9]+)\" protocol=\"HTTP\/1.1\"/<Connector port=\"\1\" protocol=\"HTTP\/1.1\" relaxedQueryChars=\"[]|\"/" \
    "${tomcatPath}/conf/server.xml"
fi

cachePath="/var/cache/magnolia"
webappFile="${cachePath}/${webappUrl##*/}"
mkdir -p "${cachePath}"

if [[ -f "${webappFile}" ]] && [[ -f "${webappFile}.sha256" ]] && \
  echo "$(tr -d '[:space:]' < "${webappFile}.sha256")  ${webappFile}" | sha256sum -c --status; then
  echo "Using Magnolia ${magnoliaVersion} (${webapp}) from the cache: ${webappFile}"
else
  echo "Downloading Magnolia ${magnoliaVersion} (${webapp}) from: ${webappUrl}"
  wget -nv -O "${webappFile}" "${webappUrl}" 2>&1
  wget -nv -O "${webappFile}.sha256" "${webappUrl}.sha256" 2>&1

  echo "Checking checksum"
  if ! echo "$(tr -d '[:space:]' < "${webappFile}.sha256")  ${webappFile}" | sha256sum -c; then
    rm -f "${webappFile}" "${webappFile}.sha256"
    exit 1
  fi
fi

if [[ "${prepare}" == "yes" ]]; then
  echo "Prepared Magnolia ${magnoliaVersion} (${webapp}) in: ${webappFile}"
  return 0
fi

webappPath="${tomcatPath}/webapps/${contextPath}"
if [[ -e "${webappPath}" ]]; then
  echo "Removing previous web application at: ${webappPath}"
  rm -rf "${webappPath}"
fi

echo "Unpacking web application to: ${webappPath}"
mkdir -p "${webappPath}"
unzip -q "${webappFile}" -d "${webappPath}"

if [[ "${databaseType}" == "mysql" ]]; then
  connectorJar="mysql-connector-j-${magnoliaMysqlConnectorVersion}.jar"
  connectorUrl="https://repo1.maven.org/maven2/com/mysql/mysql-connector-j/${magnoliaMysqlConnectorVersion}/${connectorJar}"
  echo "Downloading MySQL Connector/J ${magnoliaMysqlConnectorVersion} from: ${connectorUrl}"
  wget -nv -O "${webappPath}/WEB-INF/lib/${connectorJar}" "${connectorUrl}" 2>&1
  wget -nv -O "${webappPath}/WEB-INF/lib/${connectorJar}.sha1" "${connectorUrl}.sha1" 2>&1
  echo "Checking checksum"
  echo "$(tr -d '[:space:]' < "${webappPath}/WEB-INF/lib/${connectorJar}.sha1")  ${webappPath}/WEB-INF/lib/${connectorJar}" | sha1sum -c
  rm -f "${webappPath}/WEB-INF/lib/${connectorJar}.sha1"

  repositoryConfiguration="WEB-INF/config/repo-conf/jackrabbit-bundle-mysql-cosyses.xml"
  databaseUrl="jdbc:mysql://${databaseHost}:${databasePort}/${databaseName}?nullDatabaseMeansCurrent=true\&amp;allowPublicKeyRetrieval=true\&amp;useSSL=false"
  echo "Creating repository configuration for MySQL at: ${webappPath}/${repositoryConfiguration}"
  sed \
    -e "s|<param name=\"url\" value=\"[^\"]*\"|<param name=\"url\" value=\"${databaseUrl}\"|" \
    -e "s|<param name=\"user\" value=\"[^\"]*\"|<param name=\"user\" value=\"${databaseUser}\"|" \
    -e "s|<param name=\"password\" value=\"[^\"]*\"|<param name=\"password\" value=\"${databasePassword}\"|" \
    "${webappPath}/WEB-INF/config/repo-conf/jackrabbit-bundle-mysql-search.xml" > "${webappPath}/${repositoryConfiguration}"
else
  repositoryConfiguration="WEB-INF/config/repo-conf/jackrabbit-bundle-h2-search.xml"
fi

# The properties of the context path have the highest priority. A context path other than magnoliaAuthor or
# magnoliaPublic starts with the properties the web application has for the instance type.
propertiesPath="${webappPath}/WEB-INF/config/${contextPath}"
propertiesFile="${propertiesPath}/magnolia.properties"
if [[ "${instance}" == "author" ]]; then
  instancePropertiesFile="${webappPath}/WEB-INF/config/magnoliaAuthor/magnolia.properties"
else
  instancePropertiesFile="${webappPath}/WEB-INF/config/magnoliaPublic/magnolia.properties"
fi
mkdir -p "${propertiesPath}"
if [[ "${instancePropertiesFile}" != "${propertiesFile}" ]] && [[ -f "${instancePropertiesFile}" ]]; then
  cp "${instancePropertiesFile}" "${propertiesFile}"
fi

echo "Writing properties to: ${propertiesFile}"
cat <<EOF >> "${propertiesFile}"

# Cosyses
magnolia.update.auto=true
magnolia.bootstrap.authorInstance=$([[ "${instance}" == "author" ]] && echo "true" || echo "false")
magnolia.repositories.home=${dataPath}/repositories
magnolia.repositories.jackrabbit.config=${repositoryConfiguration}
magnolia.logs.dir=${logsPath}
magnolia.develop=$([[ "${develop}" == "yes" ]] && echo "true" || echo "false")
magnolia.exchange.history=${dataPath}/history
magnolia.author.key.location=${dataPath}/magnolia-activation-keypair.properties
magnolia.password.manager.key.location=${dataPath}/magnolia-password-manager-keypair.properties
magnolia.superuser.bootstrap.enabled=true
magnolia.superuser.bootstrap.interactive_setup=false
magnolia.superuser.bootstrap.password=${superuserPassword}
EOF

if [[ -n "${resourcesPath}" ]]; then
  echo "Using light modules in: ${resourcesPath}"
  echo "magnolia.resources.dir=${resourcesPath}" >> "${propertiesFile}"
fi

# Files in WEB-INF/bootstrap/common are imported when the repositories are created, so only on the first start
if [[ -n "${bootstrapPath}" ]]; then
  bootstrapTargetPath="${webappPath}/WEB-INF/bootstrap/common"
  mkdir -p "${bootstrapTargetPath}"
  while IFS= read -r -d '' bootstrapFile; do
    echo "Adding bootstrap file: ${bootstrapFile##*/}"
    cp "${bootstrapFile}" "${bootstrapTargetPath}/"
  done < <(find "${bootstrapPath}" -maxdepth 1 -type f \( -name '*.yaml' -o -name '*.xml' \) -print0 | sort -z)
fi

if [[ "${instance}" == "author" ]]; then
  echo "Publishing to: ${publicUrl}"
  cat <<EOF > "${propertiesPath}/microprofile-config.properties"
magnolia.publishing.receivers[0].name=public
magnolia.publishing.receivers[0].url=${publicUrl}
magnolia.publishing.receivers[0].enabled=true
EOF
  echo "magnolia.config.locations=\${magnolia.home}/WEB-INF/config/${contextPath}/microprofile-config.properties" >> "${propertiesFile}"
fi

# Tomcat adds the jar files of the library path to WEB-INF/lib, where Magnolia finds the modules in them
contextFile="${tomcatPath}/conf/Catalina/localhost/${contextPath}.xml"
if [[ -n "${libPath}" ]]; then
  echo "Adding the jar files in: ${libPath} to: ${webappPath}/WEB-INF/lib"
  mkdir -p "${contextFile%/*}"
  cat <<EOF > "${contextFile}"
<?xml version="1.0" encoding="UTF-8"?>
<Context>
  <Resources>
    <PreResources className="org.apache.catalina.webresources.DirResourceSet" base="${libPath}" webAppMount="/WEB-INF/lib"/>
  </Resources>
</Context>
EOF
  chown -R "${tomcatUser}": "${tomcatPath}/conf/Catalina"
elif [[ -f "${contextFile}" ]]; then
  echo "Removing context file of an earlier installation: ${contextFile}"
  rm -f "${contextFile}"
fi

# A logs path that exists already (e.g. mounted from a project) keeps its owner, Tomcat only needs to write into it
if [[ ! -e "${logsPath}" ]]; then
  mkdir -p "${logsPath}"
  chown "${tomcatUser}": "${logsPath}"
fi
mkdir -p "${dataPath}"
chown -R "${tomcatUser}": "${webappPath}" "${dataPath}"
if ! su -s /bin/bash -c "test -w \"${logsPath}\"" "${tomcatUser}"; then
  >&2 echo "The user ${tomcatUser} cannot write into the logs path: ${logsPath}"
  exit 1
fi
# Files written before with the default umask of Tomcat, e.g. catalina.out of a start before the installation
if [[ "${logsReadable}" == "yes" ]]; then
  find "${logsPath}" "${tomcatPath}/logs" -type f -user "${tomcatUser}" -exec chmod a+r {} +
fi

if [[ "${start}" == "yes" ]]; then
  tomcatPidFile="${tomcatPath}/temp/tomcat.pid"
  if [[ -f "${tomcatPidFile}" ]] && kill -0 "$(cat "${tomcatPidFile}")" 2>/dev/null; then
    echo "Restarting Tomcat"
    su -s /bin/bash -c "${tomcatPath}/bin/catalina.sh stop 60 -force" "${tomcatUser}"
  else
    echo "Starting Tomcat"
  fi
  if [[ ! -f /.dockerenv ]] && [[ -d /run/systemd/system ]]; then
    systemctl restart "${tomcatServiceName}"
  else
    su -s /bin/bash -c "${tomcatPath}/bin/catalina.sh start" "${tomcatUser}"
  fi

  instanceUrl="http://127.0.0.1:${port}/${contextPath}/.magnolia/admincentral"
  echo "Waiting up to ${startTimeout} seconds until Magnolia is installed and answers at: ${instanceUrl}"
  startTime=$(date +%s)
  while true; do
    response=$(curl -s -o /dev/null -w '%{http_code} %{redirect_url}' "${instanceUrl}" || true)
    statusCode="${response%% *}"
    if [[ "${response}" == *"/adminsetup"* ]]; then
      >&2 echo "Magnolia asks for the interactive admin setup instead of using the superuser password"
      exit 1
    fi
    if [[ "${statusCode}" == "200" ]] || [[ "${statusCode}" == "302" ]] || [[ "${statusCode}" == "401" ]]; then
      echo "Magnolia answers with: ${response}"
      break
    fi
    if [[ -f "${tomcatPidFile}" ]] && ! kill -0 "$(cat "${tomcatPidFile}")" 2>/dev/null; then
      >&2 echo "Tomcat is not running any more"
      tail -n 100 "${tomcatPath}/logs/catalina.out" >&2 || true
      exit 1
    fi
    if [[ $(( $(date +%s) - startTime )) -gt "${startTimeout}" ]]; then
      >&2 echo "Magnolia did not answer within ${startTimeout} seconds (last status: ${statusCode})"
      tail -n 100 "${tomcatPath}/logs/catalina.out" >&2 || true
      exit 1
    fi
    sleep 10
  done
fi
