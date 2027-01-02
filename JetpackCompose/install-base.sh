#!/bin/bash -e

# Creates an Android project with Jetpack Compose and builds it. Sourced by the version specific install.sh. New projects
# are copied from project/ (and demo/), because only Android Studio has a generator for them

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Creates an Android project with Jetpack Compose (Kotlin, Gradle) in a directory, or takes over the Android project with a
Gradle wrapper and the module app the directory already has, and builds the application. Java and the Android SDK have to
be installed (cosyses Java 17 and cosyses AndroidSDK 22.0, which needs the acceptance of Google's license), for a new
project also Gradle (cosyses Gradle 9.9), which creates the wrapper.

It is a mobile application, so no service is created.

OPTIONS:
  --help        Show this message
  --appPath     Directory of the project
  --user        System user who owns the project and builds it, default: the owner of the directory, www-data if it is
                root or the directory does not exist
  --name        Name of a new application, as shown on the device, default: Compose App
  --identifier  Unique identifier of a new application and its Kotlin package, usually a domain in reverse order,
                default: com.example. and the name
  --target      What to build: apk (to install on a device for tests, signed with a key for that), aab (bundle for app
                stores, which you have to sign) or - for nothing, default: apk
  --demo        Create a new project with a demo screen and a form, which keeps its entries in a file of the
                application (yes/no), default: no

Example: ${scriptFileName} --appPath /var/www/compose --name "My App" --identifier com.example.myapp
EOF
}

if [[ -z "${cosysesPath}" ]]; then
  >&2 echo "No cosyses path exported!"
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
  frameworkName="compose"
  frameworkPort="0"
}
source "${cosysesPath}/Cosyses/framework.sh"
source "${cosysesPath}/Java/framework.sh"
source "${cosysesPath}/AndroidSDK/framework.sh"

checkAndroidOptions "Compose App"

requireJava 17
if [[ "${target}" != "-" ]]; then
  if [[ -n "${composeProjectSuffix}" ]]; then
    # The Gradle of an older version does not work with the newest Java
    requireAndroidJava 17
  else
    composeAndroidPackages=( "platforms;android-37.2" "build-tools;36.0.0" )
  fi
  requireAndroid "${composeAndroidPackages[@]}"
fi

projectFile="settings.gradle.kts"
if [[ -f "${appPath}/settings.gradle" ]]; then
  projectFile="settings.gradle"
fi

if [[ ! -f "${appPath}/${projectFile}" ]] && [[ ! -x "$(command -v gradle)" ]]; then
  >&2 echo "A new project needs Gradle, install it first (cosyses Gradle 9.9)"
  exit 1
fi

# The wrapper is created in an empty project, which needs no downloads
createCommand="export GRADLE_USER_HOME=$(printf '%q' "${gradleHome}"); mkdir project && cd project"
createCommand+=" && touch settings.gradle.kts && gradle --no-daemon --quiet wrapper"
if [[ -n "${composeGradleVersion}" ]]; then
  createCommand+=" --gradle-version ${composeGradleVersion}"
fi
createCommand+=" && cp -r $(printf '%q' "${cosysesPath}/JetpackCompose/project")/. ."
if [[ "${demo}" == "yes" ]]; then
  createCommand+=" && cp -r $(printf '%q' "${cosysesPath}/JetpackCompose/demo")/. ."
  if [[ -n "${composeDemoChanges}" ]]; then
    createCommand+=" && sed -i -E $(printf '%q' "${composeDemoChanges}") app/src/main/kotlin/NotesScreen.kt"
  fi
fi
# The build files with the libraries of an older version
if [[ -n "${composeProjectSuffix}" ]]; then
  createCommand+=" && cp -r $(printf '%q' "${cosysesPath}/JetpackCompose/project-${composeProjectSuffix}")/. ."
fi
createCommand+=" && grep -rlE 'com[.]example[.]app|Compose App' --include='*.kt' --include='*.kts' --include='*.xml' ."
createCommand+=" | xargs sed -i 's/com[.]example[.]app/${identifier}/g; s/Compose App/${name}/g'"

cosyses \
  --applicationName Cosyses \
  --applicationScript create-project.sh \
  --appPath "${appPath}" \
  --projectFile "${projectFile}" \
  --createCommand "${createCommand}" \
  --user "${user}"

buildAndroid .
