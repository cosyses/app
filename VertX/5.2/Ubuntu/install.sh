#!/bin/bash -e

# The exact version for new projects is in project/build.gradle.kts and demo/build.gradle.kts
# Used by the sourced script
# shellcheck disable=SC2034
{
javaFramework="VertX"
javaFrameworkVersion="11"
frameworkName="vertx"
frameworkTitle="Vert.x"
frameworkPort="8888"
}

source "${cosysesPath}/Java/web/install-base.sh"
