#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
viteTitle="Svelte"
# The template of create-vite 9 needs Svelte 5.46
viteCreateVersion="6"
viteTemplate="svelte-ts"
viteDemoPath="${cosysesPath}/Svelte/demo"
viteStyleFile="src/app.css"
vitePackages="'devDependencies.svelte=~5.16.6'"
frameworkName="svelte"
}

source "${cosysesPath}/Node.js/vite-base.sh"
