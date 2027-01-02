#!/bin/bash -e

# Creates a Capacitor project and builds it for Android. Sourced by the version specific install.sh, which sets before:
#   capacitorVersion             e.g. 9.2
#   capacitorPreferencesVersion  version of @capacitor/preferences in the demo application, e.g. 9.0
#   ionicVersion                 version of @ionic/core in the demo application, e.g. 9.1
# and for an older version, which does not work with the newest tools:
#   capacitorTypeScriptVersion   version of TypeScript, default: the one of the template
#   capacitorAndroidJavaVersion  Java version its projects for Android are built with
#   capacitorAndroidPackages     list with the packages of the Android SDK they need

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Creates a project with Capacitor (TypeScript and Vite) in a directory, or takes over the Capacitor project the directory
already has (also those with Ionic and another framework). Installs its packages, builds the web application, adds the
project for Android if it is missing and builds the application. Node.js, Java and the Android SDK have to be installed
(cosyses Node.js 26.13, cosyses Java ${capacitorAndroidJavaVersion:-25} and cosyses AndroidSDK 22.0, which needs the acceptance of Google's license).

It is a mobile application, so no service is created. Applications for iOS have to be built on macOS.

OPTIONS:
  --help        Show this message
  --appPath     Directory of the project
  --user        System user who owns the project and builds it, default: the owner of the directory, www-data if it is
                root or the directory does not exist
  --name        Name of a new application, as shown on the device, default: Capacitor App
  --identifier  Unique identifier of a new application, usually a domain in reverse order, default: com.example. and the
                name
  --target      What to build: apk (to install on a device for tests, signed with a key for that), aab (bundle for app
                stores, which you have to sign) or - for nothing, default: apk
  --demo        Create a new project with a demo page with components of Ionic and a form, which keeps its entries in
                the storage of the device (yes/no), default: no

Example: ${scriptFileName} --appPath /var/www/capacitor --name "My App" --identifier com.example.myapp
EOF
}

if [[ -z "${cosysesPath}" ]]; then
  >&2 echo "No cosyses path exported!"
  echo ""
  exit 1
fi

if [[ -z "${capacitorVersion}" ]] || [[ -z "${capacitorPreferencesVersion}" ]] || [[ -z "${ionicVersion}" ]]; then
  >&2 echo "No version of Capacitor, its storage plugin and Ionic specified!"
  echo ""
  exit 1
fi

appPath=
user=
name=
identifier=
target=
demo=
source "${cosysesPath}/prepare-parameters.sh"

# There is no service, the port is only needed by the shared script
# shellcheck disable=SC2034
{
  frameworkName="capacitor"
  frameworkPort="0"
}
source "${cosysesPath}/Cosyses/framework.sh"
source "${cosysesPath}/Java/framework.sh"
source "${cosysesPath}/AndroidSDK/framework.sh"

checkAndroidOptions "Capacitor App"

# Vite 8 needs Node.js 22.12
requireNode 22.12
if [[ "${target}" != "-" ]]; then
  if [[ -n "${capacitorAndroidJavaVersion}" ]]; then
    # An older version, whose Gradle does not work with the newest Java
    requireAndroidJava "${capacitorAndroidJavaVersion}"
  else
    # The library for Android is compiled for Java 21
    requireJava 21
    capacitorAndroidPackages=( "platforms;android-37.0" "build-tools;36.0.0" )
  fi
  requireAndroid "${capacitorAndroidPackages[@]}"
fi

createCommand="npx --yes create-vite@9 project --template vanilla-ts --no-interactive && cd project"
createCommand+=" && npm pkg set name=app 'dependencies.@capacitor/core=~${capacitorVersion}.0' 'dependencies.@capacitor/android=~${capacitorVersion}.0' 'devDependencies.@capacitor/cli=~${capacitorVersion}.0'"
if [[ -n "${capacitorTypeScriptVersion}" ]]; then
  createCommand+=" && npm pkg set 'devDependencies.typescript=~${capacitorTypeScriptVersion}.0'"
fi
if [[ "${demo}" == "yes" ]]; then
  createCommand+=" && npm pkg set 'dependencies.@capacitor/preferences=~${capacitorPreferencesVersion}.0' 'dependencies.@ionic/core=~${ionicVersion}.0'"
  createCommand+=" && rm -r src public && cp -r $(printf '%q' "${cosysesPath}/Capacitor/demo")/. ."
fi
createCommand+=" && npm install && npx --no-install cap init $(printf '%q' "${name}") ${identifier} --web-dir dist"
# Installed again in the directory of the project
createCommand+=" && rm -r node_modules"

cosyses \
  --applicationName Cosyses \
  --applicationScript create-project.sh \
  --appPath "${appPath}" \
  --projectFile package.json \
  --createCommand "${createCommand}" \
  --user "${user}"

warnAboutOutdated

echo "Building web application"
runInApp npm run build

if [[ ! -d "${appPath}/android" ]]; then
  runInApp npx --no-install cap add android
else
  runInApp npx --no-install cap sync android
fi

buildAndroid android
