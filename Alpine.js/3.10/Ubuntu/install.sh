#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
viteTitle="Alpine.js"
# The template of the beginning of 2023, newer ones need a newer version
viteCreateVersion="4.0"
viteHostsConfig="yes"
viteTemplate="vanilla-ts"
viteRemove="src/counter.ts src/typescript.svg"
viteProjectPath="${cosysesPath}/Alpine.js/project"
viteDemoPath="${cosysesPath}/Alpine.js/demo"
# Its template has another icon
viteCommand="sed -i s,/favicon.svg,/vite.svg, index.html"
viteStyleFile="src/style.css"
vitePackages="'dependencies.alpinejs=~3.10.5' 'devDependencies[@types/alpinejs]=~3.7.1'"
frameworkName="alpinejs"
}

source "${cosysesPath}/Node.js/vite-base.sh"
