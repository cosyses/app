#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
symfonyLine="8.1"
symfonyTested="8.1.* and 7.4.* (PHP 8.4), other versions are untested"
}

source "${cosysesPath}/Symfony/install-base.sh"
