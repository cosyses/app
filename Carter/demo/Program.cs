using Carter;
using Demo.Data;

var builder = WebApplication.CreateBuilder(args);

builder.Services.AddCarter();
builder.Services.AddAntiforgery();
builder.AddNoteDatabase();

var app = builder.Build();

app.CreateNoteTable();
app.UseAntiforgery();

// The routes of all modules, see NotesModule.cs
app.MapCarter();

app.Run();
