#!/bin/bash -e

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Installs the Android SDK, which builds applications for Android: the command line tools 22.0 of Google (checksum
verified) and with them the packages. Can be called again to add packages, those already installed are kept. Links
sdkmanager and adb to /usr/local/bin and sets ANDROID_HOME in login shells. Needs Java 17 or newer (e.g. cosyses Java
25) and an x86_64 processor, Google offers the build tools for Linux only for it.

The packages can only be used after accepting the license of Google: https://developer.android.com/studio/terms. Without
--acceptLicense yes nothing is downloaded.

Newer versions of the command line tools load a further program without a checksum at each installation, therefore this
is the last version with a package manager of its own.

OPTIONS:
  --help           Show this message
  --acceptLicense  Accept the license of Google for the packages (yes/no), default: no
  --packages       Packages to install, separated by comma, default: platform-tools, platforms;android-37.0,
                   platforms;android-37.2 (needed by Jetpack Compose), build-tools;36.0.0 (used by version 9 of the
                   Android plugin for Gradle, if a project sets no other) and build-tools;37.0.0. All packages are shown by: sdkmanager --list
  --sdkPath        Directory of the SDK, default: /opt/android-sdk

Example: ${scriptFileName} --acceptLicense yes --packages "platforms;android-37.0,build-tools;37.0.0,ndk;28.2.13676358"
EOF
}

if [[ -z "${cosysesPath}" ]]; then
  >&2 echo "No cosyses path exported!"
  echo ""
  exit 1
fi

acceptLicense=
packages=
sdkPath=
source "${cosysesPath}/prepare-parameters.sh"

if [[ "${acceptLicense}" != "yes" ]]; then
  >&2 echo "The Android SDK needs the acceptance of the license of Google: https://developer.android.com/studio/terms"
  >&2 echo "Accept it with: --acceptLicense yes"
  exit 1
fi

if [[ -z "${packages}" ]]; then
  packages="platform-tools,platforms;android-37.0,platforms;android-37.2,build-tools;36.0.0,build-tools;37.0.0"
fi
if [[ ! "${packages}" =~ ^[A-Za-z0-9._\;,-]+$ ]]; then
  >&2 echo "Invalid packages: ${packages}"
  exit 1
fi

if [[ -z "${sdkPath}" ]]; then
  sdkPath="/opt/android-sdk"
fi

if [[ "$(uname -m)" != "x86_64" ]]; then
  >&2 echo "Unsupported architecture: $(uname -m), Google offers the build tools for Linux only for x86_64"
  exit 1
fi

javaVersion=$(java -XshowSettings:properties -version 2>&1 | grep -oP 'java\.specification\.version = \K[0-9.]+' || true)
if [[ ! "${javaVersion}" =~ ^[0-9]+$ ]] || [[ "${javaVersion}" -lt 17 ]]; then
  >&2 echo "The Android SDK needs Java 17 or newer, install it first (e.g. cosyses Java 25)"
  exit 1
fi

toolsPath="${sdkPath}/cmdline-tools/22.0"
if [[ -x "${toolsPath}/bin/sdkmanager" ]]; then
  echo "Command line tools 22.0 already installed"
else
  if ! command -v unzip > /dev/null 2>&1; then
    update-packages
    install-package unzip
  fi
  toolsName="commandlinetools-linux-15859902_latest.zip"
  downloadPath=$(mktemp -d)
  echo "Downloading: ${toolsName}"
  curl -Lsf "https://dl.google.com/android/repository/${toolsName}" -o "${downloadPath}/${toolsName}"
  echo "Verifying checksum of: ${toolsName}"
  echo "4e4c464f145a7512b57d088ac6c278c03c9eea610886b35a5e0804e74eedf583  ${downloadPath}/${toolsName}" | sha256sum --check --strict
  unzip -q "${downloadPath}/${toolsName}" -d "${downloadPath}"
  mkdir -p "${sdkPath}/cmdline-tools"
  mv "${downloadPath}/cmdline-tools" "${toolsPath}"
  rm -rf "${downloadPath}"
fi

IFS=',' read -r -a packageList <<< "${packages}"
missingPackages=()
for package in "${packageList[@]}"; do
  if [[ -f "${sdkPath}/${package//;//}/source.properties" ]]; then
    echo "Package already installed: ${package}"
  else
    missingPackages+=("${package}")
  fi
done

if [[ "${#missingPackages[@]}" -gt 0 ]]; then
  echo "Installing packages: ${missingPackages[*]}"
  # Answers the question for the license of these packages, which --acceptLicense has answered
  yes | "${toolsPath}/bin/sdkmanager" --sdk_root="${sdkPath}" "${missingPackages[@]}" | tr '\r' '\n' | grep -vE '^ *(\[|$)' || true
  for package in "${missingPackages[@]}"; do
    if [[ ! -f "${sdkPath}/${package//;//}/source.properties" ]]; then
      >&2 echo "Package was not installed: ${package}"
      exit 1
    fi
  done
fi
# Applications are built by other users
chmod -R a+rX "${sdkPath}"

ln -sf "${toolsPath}/bin/sdkmanager" /usr/local/bin/sdkmanager
if [[ -x "${sdkPath}/platform-tools/adb" ]]; then
  ln -sf "${sdkPath}/platform-tools/adb" /usr/local/bin/adb
fi
echo "export ANDROID_HOME=$(printf '%q' "${sdkPath}")" > /etc/profile.d/android-sdk.sh

echo "Android SDK in: ${sdkPath}"
