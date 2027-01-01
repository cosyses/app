#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
adonisVersion="6.17"
# AdonisJS 6 needs Node.js 20.6, the demo application 22.14
adonisNodeVersion="22.14"
frameworkOutdated="AdonisJS 6.17"
}

source "${cosysesPath}/AdonisJS/install-base.sh"
