#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
viteTitle="Vue.js"
# The template of the beginning of 2023, newer ones need a newer version
viteCreateVersion="4.0"
viteHostsConfig="yes"
viteTemplate="vue-ts"
viteDemoPath="${cosysesPath}/Vue.js/demo"
viteStyleFile="src/style.css"
vitePackages="'dependencies.vue=~3.2.47'"
frameworkName="vue"
}

source "${cosysesPath}/Node.js/vite-base.sh"
