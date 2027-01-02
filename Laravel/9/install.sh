#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
laravelLine="9"
laravelTested="^9.0 (PHP 8.2)"
frameworkOutdated="Laravel 9"
}

source "${cosysesPath}/Laravel/install-base.sh"
