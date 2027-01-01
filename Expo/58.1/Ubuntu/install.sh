#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
expoVersion="58.1"
# Template of new projects
# shellcheck disable=SC2034
expoTemplate="blank-typescript@sdk-58"
# Version of create-expo-app that creates them
# shellcheck disable=SC2034
expoCreateVersion="5.0"
# NDK that its version of React Native is built with
# shellcheck disable=SC2034
expoNdkVersion="27.1.12297006"

source "${cosysesPath}/Expo/install-base.sh"
