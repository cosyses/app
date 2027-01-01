#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
rubyFramework="Roda"
rubyFrameworkVersion="3.111"
# Roda itself runs with Ruby 2.0, the current Puma and pg need a newer one
rubyFrameworkRubyVersion="3.2"
rubyGems=( "roda ~> 3.111.0" "rack-protection ~> 4.2" "rack-unreloader ~> 2.1" "tilt ~> 2.0" )
frameworkName="roda"
frameworkPort="9292"
}

source "${cosysesPath}/Ruby/web/install-base.sh"
