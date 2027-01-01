#!/bin/bash -e

# Creates a React Native project with Expo and builds it for Android. Sourced by the version specific install.sh, which
# sets before:
#   expoVersion        e.g. 58.1
#   expoTemplate       template of a new project, e.g. blank-typescript@sdk-58
#   expoCreateVersion  version of create-expo-app that creates it, e.g. 5.0
#   expoNdkVersion     NDK that its version of React Native needs, e.g. 27.1.12297006

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Creates a React Native project with Expo (TypeScript) in a directory, or takes over the Expo project with npm the
directory already has. Installs its packages, generates the project for Android from app.json and builds the application
on this system, without the build service of Expo. Needs Node.js, exactly Java 17 (a newer one may be installed next to
it) and the Android SDK with the NDK, which needs the acceptance of Google's license:
  cosyses Node.js 26.13
  cosyses Java 17
  cosyses AndroidSDK 22.0 --packages "platforms;android-37.0,build-tools;36.0.0,build-tools;37.0.0,ndk;${expoNdkVersion},cmake;3.22.1"

It is a mobile application, so no service is created. Applications for iOS have to be built on macOS.

OPTIONS:
  --help           Show this message
  --appPath        Directory of the project
  --user           System user who owns the project and builds it, default: the owner of the directory, www-data if it
                   is root or the directory does not exist
  --name           Name of a new application, as shown on the device, default: Expo App
  --identifier     Unique identifier of a new application, usually a domain in reverse order, default: com.example. and
                   the name
  --target         What to build: apk (to install on a device for tests, signed with a key for that), aab (bundle for
                   app stores, which you have to sign) or - for nothing, default: apk
  --architectures  Processors to build for, separated by comma, default: those of the project (armeabi-v7a, arm64-v8a,
                   x86 and x86_64). Fewer are built faster, devices of today need arm64-v8a
  --demo           Create a new project with a demo screen and a form, which keeps its entries in the storage of the
                   application (yes/no), default: no

Example: ${scriptFileName} --appPath /var/www/expo --name "My App" --identifier com.example.myapp
EOF
}

if [[ -z "${cosysesPath}" ]]; then
  >&2 echo "No cosyses path exported!"
  echo ""
  exit 1
fi

if [[ -z "${expoVersion}" ]] || [[ -z "${expoTemplate}" ]] || [[ -z "${expoCreateVersion}" ]] || [[ -z "${expoNdkVersion}" ]]; then
  >&2 echo "No version of Expo, its template, create-expo-app and the NDK specified!"
  echo ""
  exit 1
fi

appPath=
user=
name=
identifier=
target=
architectures=
demo=
source "${cosysesPath}/prepare-parameters.sh"

# There is no service, the port is only needed by the shared script
# shellcheck disable=SC2034
{
  frameworkName="expo"
  frameworkPort="0"
}
source "${cosysesPath}/Cosyses/framework.sh"
source "${cosysesPath}/AndroidSDK/framework.sh"

checkAndroidOptions "Expo App"

if [[ -n "${architectures}" ]] && [[ ! "${architectures}" =~ ^(armeabi-v7a|arm64-v8a|x86|x86_64)(,(armeabi-v7a|arm64-v8a|x86|x86_64))*$ ]]; then
  >&2 echo "Invalid architectures: ${architectures}, use armeabi-v7a, arm64-v8a, x86 and x86_64, separated by comma"
  exit 1
fi

# React Native needs Node.js 22.13
requireNode 22.13
if [[ "${target}" != "-" ]]; then
  # React Native compiles with exactly this version
  androidJavaHome=$(find /usr/lib/jvm -mindepth 1 -maxdepth 1 -type d -name "java-17-openjdk*" 2>/dev/null | head -n 1)
  if [[ ! -x "${androidJavaHome:-none}/bin/javac" ]]; then
    >&2 echo "React Native needs Java 17, install it first (cosyses Java 17)"
    exit 1
  fi
  requireAndroid "platforms;android-37.0" "build-tools;36.0.0" "build-tools;37.0.0" "ndk;${expoNdkVersion}" "cmake;3.22.1"
fi

export EXPO_NO_TELEMETRY=1

createCommand="npx --yes create-expo-app@${expoCreateVersion} project --template ${expoTemplate} --no-install --yes < /dev/null"
createCommand+=" && cd project && rm -rf .git"
settings=".expo.name = \\\"${name}\\\" | .expo.slug = \\\"$(echo "${name,,}" | tr ' ' '-')\\\" | .expo.android.package = \\\"${identifier}\\\""
if [[ "${demo}" == "yes" ]]; then
  settings+=" | .expo.userInterfaceStyle = \\\"automatic\\\""
fi
createCommand+=" && jq \"${settings}\" app.json > app.new.json && mv app.new.json app.json"
createCommand+=" && npm pkg set 'dependencies.expo=~${expoVersion}.0' && npm install"
if [[ "${demo}" == "yes" ]]; then
  # Expo selects the versions that fit to it
  createCommand+=" && npx --no-install expo install expo-sqlite react-native-safe-area-context"
  createCommand+=" && cp -r $(printf '%q' "${cosysesPath}/Expo/demo")/. ."
fi
# Installed again in the directory of the project
createCommand+=" && rm -r node_modules"

cosyses \
  --applicationName Cosyses \
  --applicationScript create-project.sh \
  --appPath "${appPath}" \
  --projectFile package.json \
  --createCommand "${createCommand}" \
  --user "${user}"

if [[ "${target}" == "-" ]]; then
  exit 0
fi

# Writes the directory android or applies the changes of app.json to it
runInApp env CI=1 npx --no-install expo prebuild --platform android --no-install

# The debug variant only runs with a development server, the template signs the release variant with the key for tests
# shellcheck disable=SC2034
androidApkVariant="release"
if [[ -n "${architectures}" ]]; then
  buildAndroid android "-PreactNativeArchitectures=${architectures}"
else
  buildAndroid android
fi
