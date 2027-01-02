#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
phpFrameworkVersion="4.4"
phpFrameworkPhpVersion="7.4"
phpFrameworkNewestPhpVersion="8.2"
cakePhpCodeSnifferVersion="4.7"
phpDemoChanges="demo-4"
frameworkOutdated="CakePHP 4.4"
}

source "${cosysesPath}/CakePHP/install-base.sh"
