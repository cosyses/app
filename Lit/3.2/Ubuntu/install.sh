#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
viteTitle="Lit"
viteTemplate="lit-ts"
viteDemoPath="${cosysesPath}/Lit/demo"
viteStyleFile="src/index.css"
vitePackages="'dependencies.lit=~3.2.1'"
frameworkName="lit"
}

source "${cosysesPath}/Node.js/vite-base.sh"
