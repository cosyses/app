#!/bin/bash -e

export ASTRO_TELEMETRY_DISABLED=1

# Used by the sourced script
# shellcheck disable=SC2034
{
ssrTitle="Astro"
ssrNodeVersion="22.23.4"
ssrCreateCommand="npx --yes create-astro@5 project --template minimal --no-install --no-git --no-ai --skip-houston --yes < /dev/null"
ssrPackages="'dependencies.astro=~7.5.0' 'dependencies[@astrojs/node]=^11.2.3'"
ssrProjectPath="${cosysesPath}/Astro/project"
ssrDemoPath="${cosysesPath}/Astro/demo"
ssrDemoServerPath="src/server"
ssrDemoStyleFile="src/style.css"
ssrServerFile="dist/server/entry.mjs"
ssrProductionCommand="node dist/server/entry.mjs"
ssrDevelopmentCommand="env ASTRO_TELEMETRY_DISABLED=1 node_modules/.bin/astro dev --host 0.0.0.0 --port \"\${PORT}\" --allowed-hosts \"\${__VITE_ADDITIONAL_SERVER_ALLOWED_HOSTS}\""
frameworkName="astro"
frameworkPort="4321"
}

source "${cosysesPath}/Node.js/ssr-base.sh"
