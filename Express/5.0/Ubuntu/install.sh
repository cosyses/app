#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
serverTitle="Express"
# Express 5 needs Node.js 18, running TypeScript without a build step 22.18
serverNodeVersion="22.18"
serverPackages="'dependencies.express=~5.0.1' 'devDependencies[@types/express]=^5.0.6'"
serverPath="${cosysesPath}/Express"
frameworkName="express"
frameworkOutdated="Express 5.0"
}

source "${cosysesPath}/Node.js/server-base.sh"
