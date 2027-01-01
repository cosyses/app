#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
viteTitle="SolidJS"
# The template of create-vite 9 needs SolidJS 2
viteCreateVersion="6"
viteTemplate="solid-ts"
viteDemoPath="${cosysesPath}/SolidJS/demo"
viteStyleFile="src/index.css"
vitePackages="'dependencies.solid-js=~1.9.21'"
frameworkName="solidjs"
}

source "${cosysesPath}/Node.js/vite-base.sh"
