#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
serverTitle="Koa"
# The router needs Node.js 22 (its older versions have a security problem), running TypeScript without a build step 22.18
serverNodeVersion="22.18"
serverPackages="'dependencies.koa=~2.15.4' 'dependencies[@koa/router]=^16.0.0' 'devDependencies[@types/koa]=^2.15.4'"
serverDemoPackages="'dependencies[@koa/bodyparser]=^6.1.0'"
serverPath="${cosysesPath}/Koa"
frameworkName="koa"
frameworkOutdated="Koa 2.15"
}

source "${cosysesPath}/Node.js/server-base.sh"
