#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
viteTitle="SolidJS"
viteTemplate="solid-ts"
viteDemoPath="${cosysesPath}/SolidJS/demo"
viteStyleFile="src/index.css"
vitePackages="'dependencies.solid-js=~2.0.6' 'dependencies[@solidjs/web]=~2.0.6'"
frameworkName="solidjs"
}

source "${cosysesPath}/Node.js/vite-base.sh"
