#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
serverTitle="Koa"
# Koa 3 needs Node.js 18, its router 22, running TypeScript without a build step 22.18
serverNodeVersion="22.18"
serverPackages="'dependencies.koa=~3.3.0' 'dependencies[@koa/router]=^16.0.0' 'devDependencies[@types/koa]=^3.0.6'"
serverDemoPackages="'dependencies[@koa/bodyparser]=^6.1.0'"
serverPath="${cosysesPath}/Koa"
frameworkName="koa"
}

source "${cosysesPath}/Node.js/server-base.sh"
