#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
viteTitle="Preact"
viteTemplate="preact-ts"
viteDemoPath="${cosysesPath}/Preact/demo"
viteStyleFile="src/index.css"
vitePackages="'dependencies.preact=~10.25.4'"
frameworkName="preact"
}

source "${cosysesPath}/Node.js/vite-base.sh"
