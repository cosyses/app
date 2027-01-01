using App;
using App.Services;
using Demo.Data;
using Google.Protobuf.WellKnownTypes;
using Grpc.AspNetCore.Server;
using Grpc.Core;
using Microsoft.AspNetCore.Antiforgery;
using Microsoft.AspNetCore.Mvc;

var builder = WebApplication.CreateBuilder(args);

builder.Services.AddGrpc();
builder.Services.AddAntiforgery();
builder.AddNoteDatabase();

// The page gets its notes from the service like any other client. The port is set in .env
var grpcUrl = builder.Configuration["Kestrel:Endpoints:Grpc:Url"] ?? "http://*:5001";
builder.Services.AddGrpcClient<Notes.NotesClient>(options => options.Address = new Uri(grpcUrl.Replace("*", "localhost")));

var app = builder.Build();

app.CreateNoteTable();
app.UseAntiforgery();
app.MapGrpcService<NotesService>();

var page = new Page("gRPC for .NET demo", "gRPC for .NET", Page.VersionOf(typeof(GrpcServiceOptions)), Api: null);

app.MapGet("/", async (HttpContext http, Notes.NotesClient client, IAntiforgery antiforgery) =>
{
    var list = await client.ListAsync(new Empty());
    var notes = list.Notes.Select(note => new Note { Text = note.Text, Created = note.Created.ToDateTime() }).ToList();
    return Results.Content(page.Render(list.Database, notes, antiforgery.GetAndStoreTokens(http)), "text/html; charset=utf-8");
});

app.MapPost("/notes", async ([FromForm] string? text, Notes.NotesClient client) =>
{
    try
    {
        await client.AddAsync(new NewNote { Text = text ?? "" });
        return Results.LocalRedirect("/");
    }
    catch (RpcException exception) when (exception.StatusCode == StatusCode.InvalidArgument)
    {
        return Results.UnprocessableEntity(exception.Status.Detail);
    }
});

app.Run();
