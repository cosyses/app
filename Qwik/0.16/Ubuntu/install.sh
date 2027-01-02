#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
ssrTitle="Qwik"
# Qwik 0.16 needs Node.js 16, the SQLite database of the demo application 22.13
ssrNodeVersion="22.13"
ssrCreateCommand="npx --yes create-qwik@~0.16.2 basic project < /dev/null"
# The server with Express, which its command line tool only adds to installed projects
ssrProjectPath="${cosysesPath}/Qwik/project-0.16"
ssrPackages="'scripts[build.server]=vite build -c adaptors/express/vite.config.ts' 'scripts.serve=node server/entry.express'"
ssrPackages+=" 'devDependencies.express=^4.18.3' 'devDependencies[@types/express]=^4.17.25' 'devDependencies.compression=^1.8.1' 'devDependencies[@types/compression]=^1.7.5' 'devDependencies[@types/node]=^22.0.0'"
ssrDemoPath="${cosysesPath}/Qwik/demo-0.16"
ssrDemoServerPath="src/server"
ssrDemoStyleFile="src/global.css"
ssrServerFile="server/entry.express.mjs"
ssrProductionCommand="node server/entry.express.mjs"
ssrDevelopmentCommand="node_modules/.bin/vite --mode ssr --host 0.0.0.0 --port \"\${PORT}\" --strictPort"
frameworkName="qwik"
frameworkPort="3000"
}

source "${cosysesPath}/Node.js/ssr-base.sh"
