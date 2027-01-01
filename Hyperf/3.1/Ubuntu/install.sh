#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
phpFrameworkVersion="3.1"
phpFrameworkPhpVersion="8.1"
frameworkOutdated="Hyperf 3.1"
}

source "${cosysesPath}/Hyperf/install-base.sh"
