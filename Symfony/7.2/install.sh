#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
symfonyLine="7.2"
symfonyTested="7.2.* (PHP 8.4)"
frameworkOutdated="Symfony 7.2"
}

source "${cosysesPath}/Symfony/install-base.sh"
