#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
phpFrameworkVersion="4.14"
phpFrameworkPhpVersion="8.2"
frameworkOutdated="Slim 4.14"
}

source "${cosysesPath}/Slim/install-base.sh"
