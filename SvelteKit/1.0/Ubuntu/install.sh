#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
ssrTitle="SvelteKit"
# SvelteKit 1.0 needs Node.js 16.14, the SQLite database of the demo application 22.13
ssrNodeVersion="22.13"
# The template of its generator, which only creates projects in a dialog
ssrCreateCommand="cp -r $(printf '%q' "${cosysesPath}/SvelteKit/project-1.0") project"
ssrPackages="'devDependencies[@sveltejs/kit]=~1.0.13' 'devDependencies[@sveltejs/adapter-node]=~1.1.8'"
ssrDemoPath="${cosysesPath}/SvelteKit/demo-1.0"
ssrDemoServerPath="src/lib/server"
ssrDemoStyleFile="src/routes/style.css"
ssrServerFile="build/index.js"
ssrProductionCommand="node build/index.js"
ssrDevelopmentCommand="node_modules/.bin/vite dev --host 0.0.0.0 --port \"\${PORT}\" --strictPort"
frameworkName="sveltekit"
frameworkPort="3000"
}

source "${cosysesPath}/Node.js/ssr-base.sh"
