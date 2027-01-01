#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
nuxtVersion="3.15"
# Nuxt 3 needs Node.js 18.12, the SQLite database of the demo application 22.13
nuxtNodeVersion="22.13"
frameworkOutdated="Nuxt 3.15"
}

source "${cosysesPath}/Nuxt/install-base.sh"
