using App.Data;
using Microsoft.EntityFrameworkCore;

var builder = WebApplication.CreateBuilder(args);

builder.Services.AddRazorPages();
builder.Services.AddDbContext<NoteContext>(options =>
{
    if (builder.Configuration.GetConnectionString("PostgreSQL") is { Length: > 0 } postgresql)
    {
        options.UseNpgsql(postgresql);
    }
    else
    {
        options.UseSqlite(builder.Configuration.GetConnectionString("SQLite") ?? "Data Source=app.db");
    }
});

var app = builder.Build();

// Creates the table of the demo, applications with real data use migrations
using (var scope = app.Services.CreateScope())
{
    scope.ServiceProvider.GetRequiredService<NoteContext>().Database.EnsureCreated();
}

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
