#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
nestVersion="10.4"
nestCliVersion="10.4"
# NestJS 10 needs Node.js 16, the SQLite database of the demo application 22.13
nestNodeVersion="22.13"
frameworkOutdated="NestJS 10.4"
}

source "${cosysesPath}/NestJS/install-base.sh"
