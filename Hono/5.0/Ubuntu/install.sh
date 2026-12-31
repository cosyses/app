#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
serverTitle="Hono"
# Hono 5 needs Node.js 22.12, running TypeScript without a build step 22.18
serverNodeVersion="22.18"
serverPackages="'dependencies.hono=~5.0.0' 'dependencies[@hono/node-server]=^2.2.0'"
serverPath="${cosysesPath}/Hono"
frameworkName="hono"
}

source "${cosysesPath}/Node.js/server-base.sh"
