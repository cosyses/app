#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
serverTitle="Hono"
# Hono 4 needs Node.js 16.9, running TypeScript without a build step 22.18
serverNodeVersion="22.18"
serverPackages="'dependencies.hono=~4.6.20' 'dependencies[@hono/node-server]=^1.19.20'"
serverPath="${cosysesPath}/Hono"
frameworkName="hono"
frameworkOutdated="Hono 4.6"
}

source "${cosysesPath}/Node.js/server-base.sh"
