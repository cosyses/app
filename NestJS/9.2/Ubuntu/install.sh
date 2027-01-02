#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
nestVersion="9.2"
nestCliVersion="9.1"
# NestJS 9 needs Node.js 12, the SQLite database of the demo application 22.13
nestNodeVersion="22.13"
# The types of Node.js need a newer one than the template has
nestTypeScriptVersion="5.9"
}

source "${cosysesPath}/NestJS/install-base.sh"
