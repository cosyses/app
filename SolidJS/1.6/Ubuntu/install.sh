#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
viteTitle="SolidJS"
# The first one with a template for SolidJS
viteCreateVersion="4.4"
viteHostsConfig="yes"
viteTemplate="solid-ts"
viteDemoPath="${cosysesPath}/SolidJS/demo"
viteStyleFile="src/index.css"
# The code newer versions of its compiler write does not work with SolidJS 1.6
vitePackages="'dependencies.solid-js=~1.6.16' 'devDependencies.vite-plugin-solid=~2.5.0' 'overrides.babel-preset-solid=~1.6.16'"
frameworkName="solidjs"
}

source "${cosysesPath}/Node.js/vite-base.sh"
