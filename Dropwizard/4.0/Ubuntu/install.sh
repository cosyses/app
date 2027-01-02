#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
javaFramework="Dropwizard"
javaFrameworkVersion="17"
javaFrameworkRelease="4.0.17"
javaVariables="A new project also reads ADMIN_PORT, the port of its metrics and health
checks on 127.0.0.1 (default: 8081)."
frameworkName="dropwizard"
# Because of Jetty 11, whose last fixes are not public
frameworkOutdated="Dropwizard 4.0"
}

source "${cosysesPath}/Java/web/install-base.sh"
