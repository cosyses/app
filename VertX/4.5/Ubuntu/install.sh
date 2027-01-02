#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
javaFramework="VertX"
javaFrameworkVersion="17"
javaFrameworkRelease="4.5.38"
frameworkName="vertx"
frameworkTitle="Vert.x"
frameworkPort="8888"
}

source "${cosysesPath}/Java/web/install-base.sh"
