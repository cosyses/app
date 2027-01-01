#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
ssrTitle="TanStack Start"
# The SQLite database of the demo application needs Node.js 22.13
ssrNodeVersion="22.13"
# This version, a beta with the package @tanstack/start, has no command that creates a project
ssrCreateCommand="cp -r $(printf '%q' "${cosysesPath}/TanStackStart/project-1.92") project"
# The packages of TanStack Start and its router only work with each other in the same version
ssrPackages="'dependencies[@tanstack/start]=1.92.13' 'dependencies[@tanstack/react-router]=1.92.13'"
ssrDemoPath="${cosysesPath}/TanStackStart/demo-1.92"
ssrDemoServerPath="app/server"
ssrDemoStyleFile="app/styles.css"
ssrServerFile=".output/server/index.mjs"
ssrProductionCommand="node .output/server/index.mjs"
ssrDevelopmentCommand="node_modules/.bin/vinxi dev --host 0.0.0.0 --port \"\${PORT}\""
frameworkName="tanstackstart"
frameworkOutdated="TanStack Start 1.92"
frameworkPort="3000"
}

source "${cosysesPath}/Node.js/ssr-base.sh"
