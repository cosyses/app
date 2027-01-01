#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
phpFrameworkVersion="3.29"
phpFrameworkPhpVersion="8.3"
# The version of the project template
mezzioSkeletonVersion="3.19"
}

source "${cosysesPath}/Mezzio/install-base.sh"
