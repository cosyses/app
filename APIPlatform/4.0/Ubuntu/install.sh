#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
phpFrameworkVersion="4.0"
phpFrameworkPhpVersion="8.2"
symfonyVersion="7.2"
frameworkOutdated="API Platform 4.0"
}

source "${cosysesPath}/APIPlatform/install-base.sh"
