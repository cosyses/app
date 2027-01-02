#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
serverTitle="Koa"
# The router needs Node.js 22, running TypeScript without a build step 22.18
serverNodeVersion="22.18"
serverPackages="'dependencies.koa=~2.14.2' 'dependencies[@koa/router]=^16.0.0' 'devDependencies[@types/koa]=^2.15.4'"
serverDemoPackages="'dependencies[@koa/bodyparser]=^6.1.0'"
serverPath="${cosysesPath}/Koa"
frameworkName="koa"
}

source "${cosysesPath}/Node.js/server-base.sh"
