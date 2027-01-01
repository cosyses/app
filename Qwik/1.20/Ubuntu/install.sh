#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
ssrTitle="Qwik"
ssrNodeVersion="22.12"
# The adapter for a server with Node.js can only be added to an installed project. The packages are installed again in the
# final directory, with the versions of the routine
ssrCreateCommand="npx --yes create-qwik@1 empty project < /dev/null"
ssrCreateCommand+=" && (cd project && npm install --no-audit --no-fund && npx qwik add express --skipConfirmation=true < /dev/null && rm -r node_modules package-lock.json)"
ssrPackages="'devDependencies[@builder.io/qwik]=~1.20.5' 'devDependencies[@builder.io/qwik-city]=~1.20.5' 'devDependencies[eslint-plugin-qwik]=~1.20.5' 'devDependencies[@types/node]=^24.0.0'"
# The generator asks for older versions with known vulnerabilities, in Vite a critical one of its development server
ssrPackages+=" 'devDependencies.vite=^7.3.8' 'devDependencies[typescript-eslint]=^8.79.0'"
ssrDemoPath="${cosysesPath}/Qwik/demo"
ssrDemoServerPath="src/server"
ssrDemoStyleFile="src/global.css"
ssrServerFile="server/entry.express.js"
ssrProductionCommand="node server/entry.express.js"
ssrDevelopmentCommand="node_modules/.bin/vite --mode ssr --host 0.0.0.0 --port \"\${PORT}\" --strictPort"
frameworkName="qwik"
frameworkPort="3000"
}

source "${cosysesPath}/Node.js/ssr-base.sh"
