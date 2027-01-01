#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
# Next.js 15.1 needs Node.js 18.18 or newer
nextVersion="15.1"
nextNodeVersion="18.18"
frameworkOutdated="Next.js 15.1"
}

source "${cosysesPath}/Next.js/install-base.sh"
