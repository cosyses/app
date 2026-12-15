#!/bin/bash -e

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

OPTIONS:
  --help  Show this message

Example: ${scriptFileName}
EOF
}

# Set by the version specific install.sh which sources this script
if [[ -z "${nodejsVersion}" ]]; then
  >&2 echo "No Node.js version specified!"
  echo ""
  exit 1
fi

# Versions without NodeSource packages are installed from the binaries of the Node.js project or built from source
if [[ -n "${nodejsBinaryVersion}" ]]; then
  architecture=$(uname -m)
  if [[ "${architecture}" == "x86_64" ]]; then
    platform="linux-x64"
  elif [[ "${architecture}" == "aarch64" ]]; then
    platform="linux-arm64"
  else
    >&2 echo "Unsupported architecture: ${architecture}"
    exit 1
  fi

  install-package xz-utils

  if [[ "$(/usr/local/bin/node --version 2>/dev/null)" == "v${nodejsBinaryVersion}" ]]; then
    echo "Node.js ${nodejsBinaryVersion} already installed"
  else
    # The Node.js project keeps the builds of all versions, so this version stays installable
    downloadUrl="https://nodejs.org/dist/v${nodejsBinaryVersion}"
    fileName="node-v${nodejsBinaryVersion}-${platform}.tar.xz"
    downloadPath=$(mktemp -d)

    echo "Downloading Node.js ${nodejsBinaryVersion} from: ${downloadUrl}/${fileName}"
    wget -nv -O "${downloadPath}/${fileName}" "${downloadUrl}/${fileName}"
    wget -q -O "${downloadPath}/SHASUMS256.txt" "${downloadUrl}/SHASUMS256.txt"

    echo "Verifying checksum"
    (cd "${downloadPath}" && grep " ${fileName}\$" SHASUMS256.txt | sha256sum -c -)

    echo "Extracting to: /usr/local"
    tar -xJf "${downloadPath}/${fileName}" -C /usr/local --strip-components=1 --no-same-owner --exclude='*/CHANGELOG.md' --exclude='*/LICENSE' --exclude='*/README.md'
    rm -rf "${downloadPath}"
  fi

  echo "Installed Node.js $(/usr/local/bin/node --version) with npm $(/usr/local/bin/npm --version)"
elif [[ -n "${nodejsBuildVersion}" ]]; then
  install-package build-essential

  mkdir -p /tmp/node.js
  cd /tmp/node.js
  wget -q "https://nodejs.org/dist/v${nodejsBuildVersion}/node-v${nodejsBuildVersion}.tar.gz"
  tar xfz "node-v${nodejsBuildVersion}.tar.gz"
  cd "node-v${nodejsBuildVersion}"
  ./configure
  # One compile job per CPU can take more memory than available, so allow one job per 2 GB of available memory
  buildJobs=$(nproc)
  memoryJobs=$(awk '/^MemAvailable:/ {jobs = int($2 / 2097152); print (jobs < 1) ? 1 : jobs}' /proc/meminfo)
  if [[ -n "${memoryJobs}" ]] && [[ "${memoryJobs}" -lt "${buildJobs}" ]]; then
    buildJobs="${memoryJobs}"
  fi
  echo "Building with ${buildJobs} jobs"
  make -j"${buildJobs}"
  make install
  cd /
  rm -rf /tmp/node.js
else
  # Remove NodeSource repositories of other versions, without key ring or from the NodeSource setup script, they conflict with this one
  for aptFile in /etc/apt/sources.list.d/*.list /etc/apt/sources.list.d/*.sources; do
    if [[ -f "${aptFile}" ]] && grep -q "deb\.nodesource\.com" "${aptFile}"; then
      echo "Removing NodeSource repository from: ${aptFile}"
      if [[ "${aptFile}" == *.sources ]]; then
        rm -f "${aptFile}"
      else
        sed -i '/deb\.nodesource\.com/d' "${aptFile}"
        if [[ ! -s "${aptFile}" ]]; then
          rm -f "${aptFile}"
        fi
      fi
    fi
  done
  rm -f /etc/apt/trusted.gpg.d/nodesource*

  add-gpg-repository nodejs.list "https://deb.nodesource.com/node_${nodejsVersion%%.*}.x" nodistro main https://deb.nodesource.com/gpgkey/nodesource-repo.gpg.key

  install-package nodejs "${nodejsVersion}"
fi

if [[ -f /.dockerenv ]]; then
  echo "Creating start script at: /usr/local/bin/nodejs.sh"
  cat <<EOF > /usr/local/bin/nodejs.sh
#!/usr/bin/env bash
trap stop SIGTERM SIGINT SIGQUIT SIGHUP ERR
stop() {
  echo "Stopping Node.js"
  exit
}
for command in "\$@"; do
  echo "Run: \${command}"
  /bin/bash "\${command}"
done
echo "Starting Node.js"
tail -f /dev/null & wait \$!
EOF
  chmod +x /usr/local/bin/nodejs.sh
fi
