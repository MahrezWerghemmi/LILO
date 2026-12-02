using Lilo.Infrastructure;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Mvc.Testing;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Infrastructure;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.DependencyInjection.Extensions;
using Microsoft.Extensions.Logging;

namespace Lilo.Api.Tests;

public sealed class ApiFactory : WebApplicationFactory<Program>
{
    private readonly string _databaseName = $"lilo-tests-{Guid.NewGuid():N}";

    protected override void ConfigureWebHost(IWebHostBuilder builder)
    {
        builder.UseEnvironment("Development");
        builder.ConfigureLogging(logging => logging.AddConsole());
        builder.ConfigureServices(services =>
        {
            services.RemoveAll<DbContextOptions<LiloDbContext>>();
            services.RemoveAll<IDbContextOptionsConfiguration<LiloDbContext>>();
            services.RemoveAll<LiloDbContext>();
            services.AddDbContext<LiloDbContext>(options => options.UseInMemoryDatabase(_databaseName));
        });
    }
}
