#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
locoVersion="0.13"
locoRustVersion="1.94"
# Its projects do not escape values in development and have no settings for production, and the demo needs another way to
# create tables and a protection of its form. These files are in project-0.13 and demo-0.13
locoProjectSuffix="0.13"
}

source "${cosysesPath}/Loco/install-base.sh"
