#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
capacitorVersion="6.2"
# The storage plugin and the components of Ionic in the demo application
capacitorPreferencesVersion="6.0"
ionicVersion="8.4"
# Its command line tool reads capacitor.config.ts with functions that TypeScript 7 does not have anymore
capacitorTypeScriptVersion="5.9"
# Its projects for Android use Gradle 8.2, which does not work with Java 21 or newer
capacitorAndroidJavaVersion="17"
capacitorAndroidPackages=( "platforms;android-34" "build-tools;34.0.0" )
# Because of the package tar in its command line tool
frameworkOutdated="Capacitor 6.2"
}

source "${cosysesPath}/Capacitor/install-base.sh"
