#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
serverTitle="Express"
# Express 4 needs an older Node.js, running TypeScript without a build step 22.18
serverNodeVersion="22.18"
serverPackages="'dependencies.express=~4.18.3' 'devDependencies[@types/express]=^4.17.25'"
serverPath="${cosysesPath}/Express"
serverDemoChanges="${serverPath}/demo-4"
frameworkName="express"
}

source "${cosysesPath}/Node.js/server-base.sh"
