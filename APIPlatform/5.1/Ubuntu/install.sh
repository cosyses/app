#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
phpFrameworkVersion="5.1"
# The version Symfony 8.1 needs
phpFrameworkPhpVersion="8.4"
symfonyVersion="8.1"
}

source "${cosysesPath}/APIPlatform/install-base.sh"
