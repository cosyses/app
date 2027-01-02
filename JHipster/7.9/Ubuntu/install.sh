#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
jhipsterVersion="7.9"
jhipsterJavaVersion="17"
# The build of its applications refuses newer ones
javaNewestVersion="19"
jhipsterNodeVersion="16.17"
jhipsterNeedsGit="yes"
springEscapes="placeholder"
# Its generator asks whether it may send statistics, except in a pipeline, and then sends none
jhipsterAsks="yes"
}

source "${cosysesPath}/JHipster/install-base.sh"
