#!/bin/bash -e

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Installs Apache Tomcat from the Apache archive (checked against its SHA-512 checksum and signature) into
/opt/<serviceName>. Java is installed with Cosyses first if there is no java command.

OPTIONS:
  --help                  Show this message
  --port                  HTTP port, default: 8080
  --shutdownPort          Shutdown port, default: 8005
  --serviceName           Name of the service, also used for the installation path (/opt/<name>), default: tomcat
  --userName              Name of the user running Tomcat, default: tomcat
  --heapSize              Maximum heap size of the JVM, e.g. 2g, default: 1g
  --javaOptions           Additional options of the JVM (CATALINA_OPTS)
  --removeDefaultWebapps  Remove the web applications shipped with Tomcat (ROOT, docs, examples, manager,
                          host-manager) (yes/no), default: yes

Example: ${scriptFileName} --port 8080 --heapSize 2g
EOF
}

if [[ -z "${cosysesPath}" ]]; then
  >&2 echo "No cosyses path exported!"
  echo ""
  exit 1
fi

port=
shutdownPort=
serviceName=
userName=
heapSize=
javaOptions=
removeDefaultWebapps=
source "${cosysesPath}/prepare-parameters.sh"

if [[ -z "${port}" ]]; then
  port="8080"
fi

if [[ -z "${shutdownPort}" ]]; then
  shutdownPort="8005"
fi

if [[ -z "${serviceName}" ]]; then
  serviceName="tomcat"
fi

if [[ -z "${userName}" ]]; then
  userName="tomcat"
fi

if [[ -z "${heapSize}" ]]; then
  heapSize="1g"
fi

if [[ -z "${removeDefaultWebapps}" ]]; then
  removeDefaultWebapps="yes"
fi

if [[ "${removeDefaultWebapps}" != "yes" ]] && [[ "${removeDefaultWebapps}" != "no" ]]; then
  >&2 echo "Invalid value for removeDefaultWebapps: ${removeDefaultWebapps}, use yes or no"
  exit 1
fi

# Set by the version specific install.sh which sources this script
if [[ -z "${tomcatVersion}" ]]; then
  >&2 echo "No Tomcat version specified!"
  echo ""
  exit 1
fi

if [[ -z "${tomcatJavaVersion}" ]]; then
  >&2 echo "No Java version for Tomcat specified!"
  echo ""
  exit 1
fi

tomcatMajorVersion="${tomcatVersion%%.*}"
tomcatPath="/opt/${serviceName}"

if [[ -z "$(command -v java)" ]]; then
  cosyses Java "${tomcatJavaVersion}"
fi

install-package ca-certificates
install-package wget
install-package gnupg
install-package procps

ensure-user -u "${userName}"

if [[ ! -e "${tomcatPath}" ]]; then
  tomcatArchive="apache-tomcat-${tomcatVersion}.tar.gz"
  tomcatDownloadUrl="https://archive.apache.org/dist/tomcat/tomcat-${tomcatMajorVersion}/v${tomcatVersion}/bin"
  tomcatKeysUrl="https://archive.apache.org/dist/tomcat/tomcat-${tomcatMajorVersion}/KEYS"
  downloadPath=$(mktemp -d)
  cd "${downloadPath}"

  echo "Downloading Tomcat ${tomcatVersion} from: ${tomcatDownloadUrl}/${tomcatArchive}"
  wget -nv "${tomcatDownloadUrl}/${tomcatArchive}" 2>&1
  wget -nv "${tomcatDownloadUrl}/${tomcatArchive}.sha512" 2>&1
  wget -nv "${tomcatDownloadUrl}/${tomcatArchive}.asc" 2>&1
  wget -nv -O KEYS "${tomcatKeysUrl}" 2>&1

  echo "Checking checksum"
  sha512sum -c "${tomcatArchive}.sha512"

  echo "Checking signature"
  mkdir -m 700 gnupg
  gpg --batch --quiet --homedir gnupg --import KEYS 2>/dev/null || true
  gpg --batch --homedir gnupg --verify "${tomcatArchive}.asc" "${tomcatArchive}"

  echo "Unpacking Tomcat to: ${tomcatPath}"
  mkdir -p "${tomcatPath}"
  tar -xzf "${tomcatArchive}" -C "${tomcatPath}" --strip-components=1

  cd /
  rm -rf "${downloadPath}"

  if [[ "${removeDefaultWebapps}" == "yes" ]]; then
    echo "Removing the default web applications"
    rm -rf "${tomcatPath}/webapps/"{ROOT,docs,examples,manager,host-manager}
  fi
else
  echo "Tomcat is already installed at: ${tomcatPath}"
fi

echo "Setting HTTP port to: ${port} and shutdown port to: ${shutdownPort}"
sed -i -E \
  -e "s/<Server port=\"[0-9-]+\" shutdown=\"SHUTDOWN\">/<Server port=\"${shutdownPort}\" shutdown=\"SHUTDOWN\">/" \
  -e "s/<Connector port=\"[0-9]+\" protocol=\"HTTP\/1.1\"/<Connector port=\"${port}\" protocol=\"HTTP\/1.1\"/" \
  "${tomcatPath}/conf/server.xml"

echo "Creating environment at: ${tomcatPath}/bin/setenv.sh"
cat <<EOF > "${tomcatPath}/bin/setenv.sh"
CATALINA_PID="${tomcatPath}/temp/tomcat.pid"
CATALINA_OPTS="-Xms256m -Xmx${heapSize} -Djava.awt.headless=true -Dfile.encoding=UTF-8 ${javaOptions}"
EOF

chown -R "${userName}": "${tomcatPath}"

startCommand="su -s /bin/bash -c \"${tomcatPath}/bin/catalina.sh start\" ${userName}"
stopCommand="su -s /bin/bash -c \"${tomcatPath}/bin/catalina.sh stop 60 -force\" ${userName}"

echo "Creating start script at: /usr/local/bin/${serviceName}.sh"
cat <<EOF > "/usr/local/bin/${serviceName}.sh"
#!/usr/bin/env bash
trap stop SIGTERM SIGINT SIGQUIT SIGHUP ERR
stop() {
  echo "Stopping Tomcat"
  ${stopCommand}
  exit
}
for command in "\$@"; do
  echo "Run: \${command}"
  /bin/bash "\${command}"
done
echo "Starting Tomcat"
${startCommand}
tail -f /dev/null & wait \$!
EOF
chmod +x "/usr/local/bin/${serviceName}.sh"

if [[ -f /.dockerenv ]]; then
  if [[ -d /usr/local/lib/start/ ]]; then
    echo "Creating start script at: /usr/local/lib/start/10-${serviceName}.sh"
    cat <<EOF > "/usr/local/lib/start/10-${serviceName}.sh"
#!/usr/bin/env bash
echo "Starting Tomcat"
${startCommand}
EOF
    chmod +x "/usr/local/lib/start/10-${serviceName}.sh"
  fi

  if [[ -d /usr/local/lib/stop/ ]]; then
    echo "Creating stop script at: /usr/local/lib/stop/10-${serviceName}.sh"
    cat <<EOF > "/usr/local/lib/stop/10-${serviceName}.sh"
#!/usr/bin/env bash
echo "Stopping Tomcat"
${stopCommand}
EOF
    chmod +x "/usr/local/lib/stop/10-${serviceName}.sh"
  fi
elif [[ -d /run/systemd/system ]]; then
  echo "Creating service at: /etc/systemd/system/${serviceName}.service"
  cat <<EOF > "/etc/systemd/system/${serviceName}.service"
[Unit]
Description=Apache Tomcat ${tomcatVersion}
After=network.target

[Service]
Type=forking
User=${userName}
Group=${userName}
PIDFile=${tomcatPath}/temp/tomcat.pid
ExecStart=${tomcatPath}/bin/catalina.sh start
ExecStop=${tomcatPath}/bin/catalina.sh stop 60 -force

[Install]
WantedBy=multi-user.target
EOF
  systemctl daemon-reload
  systemctl enable "${serviceName}"
  systemctl restart "${serviceName}"
fi

"${tomcatPath}/bin/version.sh"
