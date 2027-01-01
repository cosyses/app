#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
ssrTitle="Qwik"
# Qwik 1.12 needs Node.js 18.17, the SQLite database of the demo application 22.13
ssrNodeVersion="22.13"
ssrPackages="'devDependencies[@builder.io/qwik]=~1.12.1' 'devDependencies[@builder.io/qwik-city]=~1.12.1' 'devDependencies[eslint-plugin-qwik]=~1.12.1' 'devDependencies[@types/node]=^22.0.0'"
# Qwik 1.12 asks for Vite 5, whose development server lets everyone who reaches it run code (CVE-2026-140097). The oldest
# version with a fix is 6.4.6
ssrPackages+=" 'devDependencies.vite=^6.4.6' 'overrides.vite=^6.4.6'"
# The adapter for a server with Node.js can only be added to an installed project, and a newer Qwik would add files that
# 1.12 does not work with. The packages are installed again in the final directory
ssrCreateCommand="npx --yes create-qwik@~1.12.1 empty project < /dev/null"
ssrCreateCommand+=" && (cd project && npm pkg set ${ssrPackages} && npm install --no-audit --no-fund && npx qwik add express --skipConfirmation=true < /dev/null && rm -r node_modules package-lock.json)"
ssrDemoPath="${cosysesPath}/Qwik/demo"
ssrDemoServerPath="src/server"
ssrDemoStyleFile="src/global.css"
ssrServerFile="server/entry.express.js"
ssrProductionCommand="node server/entry.express.js"
ssrDevelopmentCommand="node_modules/.bin/vite --mode ssr --host 0.0.0.0 --port \"\${PORT}\" --strictPort"
frameworkName="qwik"
frameworkOutdated="Qwik 1.12"
frameworkPort="3000"
}

source "${cosysesPath}/Node.js/ssr-base.sh"
