#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
rubyFramework="Roda"
rubyFrameworkVersion="3.87"
# Roda itself runs with Ruby 1.9.2, the current Puma and pg need a newer one
rubyFrameworkRubyVersion="3.2"
rubyGems=( "roda ~> 3.87.0" "rack-protection ~> 4.2" "rack-unreloader ~> 2.1" "tilt ~> 2.0" )
frameworkName="roda"
frameworkPort="9292"
}

source "${cosysesPath}/Ruby/web/install-base.sh"
