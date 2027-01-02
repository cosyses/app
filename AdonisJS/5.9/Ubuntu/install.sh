#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
adonisVersion="5.9"
# AdonisJS 5 needs Node.js 14.15, the package for PostgreSQL 16
adonisNodeVersion="16.0"
}

source "${cosysesPath}/AdonisJS/install-base.sh"
