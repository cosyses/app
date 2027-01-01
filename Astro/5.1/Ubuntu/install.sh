#!/bin/bash -e

export ASTRO_TELEMETRY_DISABLED=1

# Used by the sourced script
# shellcheck disable=SC2034
{
ssrTitle="Astro"
# Astro 5.1 needs Node.js 18.17, the SQLite database of the demo application 22.13
ssrNodeVersion="22.13"
ssrCreateCommand="npx --yes create-astro@4 project --template minimal --no-install --no-git --skip-houston --yes < /dev/null"
# The template is the one of the newest Astro, which needs a newer Node.js
ssrPackages="'dependencies.astro=~5.1.10' 'dependencies[@astrojs/node]=~9.0.3' 'engines.node=>=22.13.0'"
ssrProjectPath="${cosysesPath}/Astro/project-5.1"
ssrDemoPath="${cosysesPath}/Astro/demo"
ssrDemoServerPath="src/server"
ssrDemoStyleFile="src/style.css"
ssrServerFile="dist/server/entry.mjs"
ssrProductionCommand="node dist/server/entry.mjs"
ssrDevelopmentCommand="env ASTRO_TELEMETRY_DISABLED=1 node_modules/.bin/astro dev --host 0.0.0.0 --port \"\${PORT}\""
frameworkName="astro"
frameworkOutdated="Astro 5.1"
frameworkPort="4321"
}

source "${cosysesPath}/Node.js/ssr-base.sh"
