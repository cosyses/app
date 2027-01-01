#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
ssrTitle="SvelteKit"
# SvelteKit 2 needs Node.js 18.13, the SQLite database of the demo application 22.13
ssrNodeVersion="22.13"
ssrCreateCommand="npx --yes sv@0.6 create project --template minimal --types ts --no-add-ons --no-install < /dev/null"
# The project uses the adapter for Node.js instead
ssrCreateCommand+=" && (cd project && npm pkg delete 'devDependencies[@sveltejs/adapter-auto]')"
ssrPackages="'devDependencies[@sveltejs/kit]=~2.15.3' 'devDependencies[@sveltejs/adapter-node]=^5.2.16'"
ssrProjectPath="${cosysesPath}/SvelteKit/project-2.15"
ssrDemoPath="${cosysesPath}/SvelteKit/demo-2.15"
ssrDemoServerPath="src/lib/server"
ssrDemoStyleFile="src/routes/style.css"
ssrServerFile="build/index.js"
ssrProductionCommand="node build/index.js"
ssrDevelopmentCommand="node_modules/.bin/vite dev --host 0.0.0.0 --port \"\${PORT}\" --strictPort"
frameworkName="sveltekit"
frameworkOutdated="SvelteKit 2.15"
frameworkPort="3000"
}

source "${cosysesPath}/Node.js/ssr-base.sh"
