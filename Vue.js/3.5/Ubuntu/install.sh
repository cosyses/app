#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
viteTitle="Vue.js"
viteTemplate="vue-ts"
viteDemoPath="${cosysesPath}/Vue.js/demo"
viteStyleFile="src/style.css"
vitePackages="'dependencies.vue=~3.5.0'"
frameworkName="vue"
}

source "${cosysesPath}/Node.js/vite-base.sh"
