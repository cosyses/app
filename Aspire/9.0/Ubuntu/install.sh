#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
aspireVersion="9.0"
aspireDotNetVersion="9.0"
# The Aspire CLI is newer
aspireCli="no"
frameworkOutdated="Aspire 9.0"
}

source "${cosysesPath}/Aspire/install-base.sh"
