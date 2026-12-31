#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
viteTitle="Svelte"
viteTemplate="svelte-ts"
viteDemoPath="${cosysesPath}/Svelte/demo"
viteStyleFile="src/app.css"
vitePackages="'devDependencies.svelte=~5.64.0'"
frameworkName="svelte"
}

source "${cosysesPath}/Node.js/vite-base.sh"
