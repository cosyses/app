#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
viteTitle="Alpine.js"
viteTemplate="vanilla-ts"
viteRemove="src/counter.ts src/assets public/icons.svg"
viteProjectPath="${cosysesPath}/Alpine.js/project"
viteDemoPath="${cosysesPath}/Alpine.js/demo"
viteStyleFile="src/style.css"
vitePackages="'dependencies.alpinejs=~3.14.9' 'devDependencies[@types/alpinejs]=^3.13.11'"
frameworkName="alpinejs"
}

source "${cosysesPath}/Node.js/vite-base.sh"
