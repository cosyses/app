#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
laravelLine="13"
laravelTested="^13.0 and ^12.0 (PHP 8.4), older versions are untested"
}

source "${cosysesPath}/Laravel/install-base.sh"
