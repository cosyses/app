using Demo.Data;

var builder = WebApplication.CreateBuilder(args);

builder.Services.AddRazorPages();
builder.AddNoteDatabase();

var app = builder.Build();

app.CreateNoteTable();

if (!app.Environment.IsDevelopment())
{
    app.UseExceptionHandler("/Error");
}

app.UseRouting();

app.UseAuthorization();

app.MapStaticAssets();
app.MapRazorPages()
   .WithStaticAssets();

app.Run();
