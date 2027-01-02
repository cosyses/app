#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
serverTitle="Fastify"
# Fastify 4 needs Node.js 14, running TypeScript without a build step 22.18
serverNodeVersion="22.18"
serverPackages="'dependencies.fastify=~4.10.2'"
serverDemoPackages="'dependencies[@fastify/formbody]=^7.4.0'"
serverPath="${cosysesPath}/Fastify"
serverDemoChanges="${serverPath}/demo-4"
frameworkName="fastify"
}

source "${cosysesPath}/Node.js/server-base.sh"
