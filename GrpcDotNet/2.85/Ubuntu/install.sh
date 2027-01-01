#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
dotNetFramework="gRPC for .NET"
dotNetDirectory="GrpcDotNet"
dotNetVersion="10.0"
dotNetTemplates=( grpc )
dotNetPackages=( "Grpc.AspNetCore 2.85.*" )
dotNetGrpc="yes"
dotNetPage="yes"
# The demo has a service of its own and uses it as a client, too
dotNetDemoCommand="rm Protos/greet.proto Services/GreeterService.cs && sed -i 's/greet.proto\" GrpcServices=\"Server\"/notes.proto\" GrpcServices=\"Both\"/' App.csproj"
frameworkName="grpcdotnet"
}

source "${cosysesPath}/DotNet/web/install-base.sh"
