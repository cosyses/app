#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
viteTitle="Svelte"
# The template of the beginning of 2023, newer ones need a newer version
viteCreateVersion="4.0"
viteHostsConfig="yes"
viteTemplate="svelte-ts"
viteDemoPath="${cosysesPath}/Svelte/demo-3"
viteStyleFile="src/app.css"
vitePackages="'devDependencies.svelte=~3.55.1'"
frameworkName="svelte"
}

source "${cosysesPath}/Node.js/vite-base.sh"
