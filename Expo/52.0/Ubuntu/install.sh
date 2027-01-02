#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
expoVersion="52.0"
frameworkOutdated="Expo 52.0"
# Template of new projects
expoTemplate="blank-typescript@sdk-52"
# Version of create-expo-app that creates them
expoCreateVersion="5.0"
# What its version of React Native is built with
expoNdkVersion="26.1.10909125"
expoAndroidPackages=( "platforms;android-35" "build-tools;34.0.0" "build-tools;35.0.0" )
# The build needs more memory for classes than the 512 MB its template sets
expoBuildOptions=( "-Dorg.gradle.jvmargs=-Xmx2048m -XX:MaxMetaspaceSize=1024m" )
}

source "${cosysesPath}/Expo/install-base.sh"
