#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
ssrTitle="TanStack Start"
# TanStack Start needs Node.js 22.12, Nitro, which builds its server, 22.22
ssrNodeVersion="22.22"
# Without the variable, the generator sends usage data
ssrCreateCommand="TANSTACK_CLI_TELEMETRY_DISABLED=1 npx --yes @tanstack/cli@0 create project --framework react --blank --deployment nitro --package-manager npm --no-install --no-git --no-intent --yes < /dev/null"
# TanStack Start needs exactly this version of the router, a second one in the project would break it
ssrPackages="'dependencies[@tanstack/react-start]=1.170.3' 'dependencies[@tanstack/react-router]=1.172.1'"
ssrDemoPath="${cosysesPath}/TanStackStart/demo"
ssrDemoServerPath="src/server"
ssrDemoStyleFile="src/styles.css"
ssrServerFile=".output/server/index.mjs"
ssrProductionCommand="node .output/server/index.mjs"
ssrDevelopmentCommand="node_modules/.bin/vite dev --host 0.0.0.0 --port \"\${PORT}\" --strictPort"
frameworkName="tanstackstart"
frameworkPort="3000"
}

source "${cosysesPath}/Node.js/ssr-base.sh"
