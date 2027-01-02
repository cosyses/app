#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
symfonyLine="6.2"
symfonyTested="6.2.* (PHP 8.2)"
frameworkOutdated="Symfony 6.2"
}

source "${cosysesPath}/Symfony/install-base.sh"
