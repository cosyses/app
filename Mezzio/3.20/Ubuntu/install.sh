#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
phpFrameworkVersion="3.20"
phpFrameworkPhpVersion="8.1"
phpFrameworkNewestPhpVersion="8.4"
# The version of the project template
mezzioSkeletonVersion="3.17"
}

source "${cosysesPath}/Mezzio/install-base.sh"
