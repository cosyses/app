#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
phpFrameworkVersion="4.5"
phpFrameworkPhpVersion="8.1"
# PHP 8.4 has a method of its own with the name of one of its methods
phpFrameworkNewestPhpVersion="8.3"
frameworkOutdated="CodeIgniter 4.5"
}

source "${cosysesPath}/CodeIgniter/install-base.sh"
