#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
laravelLine="11"
laravelTested="^11.0 (PHP 8.4)"
frameworkOutdated="Laravel 11"
}

source "${cosysesPath}/Laravel/install-base.sh"
