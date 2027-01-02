#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
serverTitle="Elysia"
# node:sqlite of the demo application is tested with Bun 1.5
serverBunVersion="1.5"
serverPackages="'dependencies.elysia=~0.1.2'"
serverPath="${cosysesPath}/Elysia"
serverDemoChanges="${serverPath}/demo-0.1"
frameworkName="elysia"
}

source "${cosysesPath}/Node.js/server-base.sh"
