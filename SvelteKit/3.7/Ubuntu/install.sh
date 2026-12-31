#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
ssrTitle="SvelteKit"
ssrNodeVersion="22.17"
ssrCreateCommand="npx --yes sv@1 create project --template minimal --types ts --add sveltekit-adapter=adapter:node --no-install --no-dir-check < /dev/null"
ssrPackages="'devDependencies[@sveltejs/kit]=~3.7.0'"
ssrDemoPath="${cosysesPath}/SvelteKit/demo"
ssrDemoServerPath="src/lib/server"
ssrDemoStyleFile="src/routes/style.css"
ssrServerFile="build/index.js"
ssrProductionCommand="node build/index.js"
ssrDevelopmentCommand="node_modules/.bin/vite dev --host 0.0.0.0 --port \"\${PORT}\" --strictPort"
frameworkName="sveltekit"
frameworkPort="3000"
}

source "${cosysesPath}/Node.js/ssr-base.sh"
