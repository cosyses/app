using Microsoft.Extensions.Configuration;

var builder = DistributedApplication.CreateBuilder(args);

// From .env, whose other variables the web project gets as they are
var port = builder.Configuration.GetValue("ASPNETCORE_HTTP_PORTS", 5000);

builder.AddDotnetProject("web", "../Web/Web.csproj", options => options.ExcludeLaunchProfile = true)
    .WithHttpEndpoint(port: port, isProxied: false)
    .WithEndpoint("http", endpoint => endpoint.TargetHost = "*")
    .WithHttpHealthCheck("/health");

builder.Build().Run();
