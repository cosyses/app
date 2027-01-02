#!/bin/bash -e

export ASTRO_TELEMETRY_DISABLED=1
# Used by the sourced script
# shellcheck disable=SC2034
{
ssrTitle="Astro"
# Astro 1.8 needs Node.js 14.18, the SQLite database of the demo application 22.13
ssrNodeVersion="22.13"
# Its generator downloads the template of the newest Astro
ssrCreateCommand="cp -r $(printf '%q' "${cosysesPath}/Astro/project-1.8") project"
ssrPackages="'dependencies.astro=~1.8.0' 'dependencies[@astrojs/node]=~4.0.0'"
ssrDemoPath="${cosysesPath}/Astro/demo"
ssrDemoServerPath="src/server"
ssrDemoStyleFile="src/style.css"
ssrServerFile="dist/server/entry.mjs"
ssrProductionCommand="node dist/server/entry.mjs"
ssrDevelopmentCommand="env ASTRO_TELEMETRY_DISABLED=1 node_modules/.bin/astro dev --host 0.0.0.0 --port \"\${PORT}\""
frameworkName="astro"
frameworkPort="4321"
}

source "${cosysesPath}/Node.js/ssr-base.sh"
