#!/bin/bash -e

# Functions for the routines of Android applications, sourced after Cosyses/framework.sh

androidPath="${ANDROID_HOME:-/opt/android-sdk}"

# Sets the defaults of the options name, identifier and target, and checks them. The first argument is the default name
checkAndroidOptions()
{
  if [[ -z "${name}" ]]; then
    name="${1}"
  fi
  if [[ ! "${name}" =~ ^[A-Za-z][A-Za-z0-9\ -]*$ ]]; then
    >&2 echo "Invalid name: ${name}, use letters, digits, blanks and -"
    exit 1
  fi
  if [[ -z "${identifier}" ]]; then
    identifier="com.example.$(echo "${name,,}" | tr -dc 'a-z0-9')"
  fi
  if [[ ! "${identifier}" =~ ^[a-z][a-z0-9_]*(\.[a-z][a-z0-9_]*)+$ ]]; then
    >&2 echo "Invalid identifier: ${identifier}, use lower case letters, digits and _ with dots between them, e.g. com.example.myapp"
    exit 1
  fi
  if [[ -z "${target}" ]]; then
    target="apk"
  fi
  if [[ ! "${target}" =~ ^(apk|aab|-)$ ]]; then
    >&2 echo "Invalid target: ${target}, use apk, aab or -"
    exit 1
  fi
}

# Fails if a package of the Android SDK is missing, e.g. requireAndroid "platforms;android-37.0" "build-tools;37.0.0". It
# is not installed here, because that needs the acceptance of Google's license
requireAndroid()
{
  local package
  local packages
  for package in "$@"; do
    if [[ ! -f "${androidPath}/${package//;//}/source.properties" ]]; then
      packages=$(IFS=,; echo "$*")
      >&2 echo "Package of the Android SDK not found in ${androidPath}: ${package}"
      >&2 echo "Install it first: cosyses AndroidSDK 22.0 --packages \"${packages}\" --acceptLicense yes"
      >&2 echo "With --acceptLicense yes you accept the license of Google: https://developer.android.com/studio/terms"
      return 1
    fi
  done
}

# Sets androidJavaHome to the installed Java of exactly this version, also if java itself is a newer one. For projects that
# do not work with a newer version
requireAndroidJava()
{
  androidJavaHome=$(find /usr/lib/jvm -mindepth 1 -maxdepth 1 -type d -name "java-${1}-openjdk*" 2>/dev/null | head -n 1)
  if [[ ! -x "${androidJavaHome:-none}/bin/javac" ]]; then
    >&2 echo "The project needs Java ${1}, install it first (cosyses Java ${1})"
    return 1
  fi
}

# Builds the target with the Gradle wrapper in the directory of the project (e.g. android, or . for the project itself),
# further arguments are passed on to Gradle. Optionally set before: androidApkVariant, the variant built as .apk (default:
# debug), and androidJavaHome, the directory of the Java version to use
buildAndroid()
{
  local path="${1}"
  local variant="${androidApkVariant:-debug}"
  local task
  local outputPath="${appPath}/${path}"
  if [[ "${path}" == "." ]]; then
    outputPath="${appPath}"
  fi
  shift
  case "${target}" in
    -) return 0 ;;
    apk)
      task="assemble${variant^}"
      outputPath+="/app/build/outputs/apk/${variant}"
      ;;
    aab)
      task="bundleRelease"
      outputPath+="/app/build/outputs/bundle/release"
      ;;
  esac
  echo "Building: ${target}"
  runInApp mkdir -p "${userHome}/.android"
  # Gradle and the Android plugin take the home from /etc/passwd otherwise, which www-data can not write to
  runInApp env ANDROID_HOME="${androidPath}" ANDROID_USER_HOME="${userHome}/.android" \
    GRADLE_USER_HOME="${GRADLE_USER_HOME:-${userHome}/.gradle}" JAVA_HOME="${androidJavaHome:-${JAVA_HOME}}" \
    bash -c "cd $(printf '%q' "${path}") && exec ./gradlew --no-daemon --console=plain -Duser.home=$(printf '%q' "${userHome}") -Pkotlin.compiler.execution.strategy=in-process \"\$@\"" \
    gradlew ":app:${task}" "$@"
  echo "Built:"
  find "${outputPath}" -type f -name "*.${target}"
}
