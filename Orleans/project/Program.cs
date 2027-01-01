using App;

var builder = WebApplication.CreateBuilder(args);

// One server on this computer (ports 11111 and 30000 of localhost), several need a clustering provider
builder.UseOrleans(silo => silo.UseLocalhostClustering());

var app = builder.Build();

app.MapGet("/", async (IGrainFactory grains) => new { Visits = await grains.GetGrain<ICounterGrain>("visits").Increment() });

app.Run();
