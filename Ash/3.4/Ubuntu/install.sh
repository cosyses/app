#!/bin/bash -e

# Used by the sourced scripts
# shellcheck disable=SC2034
{
ashVersion="3.4"
# The last one of this line, and the packages that work with it
ashRelease="3.4.74"
ashPhoenixVersion="2.1"
ashPostgresVersion="2.5"
ashSqliteVersion="0.2"
# New projects are created with this version of Phoenix
phoenixVersion="1.7"
phoenixElixirVersion="1.17"
frameworkOutdated="Ash 3.4"
}

source "${cosysesPath}/Ash/install-base.sh"
