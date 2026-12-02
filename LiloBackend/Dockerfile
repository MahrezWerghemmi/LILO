FROM mcr.microsoft.com/dotnet/sdk:10.0 AS build
WORKDIR /src
COPY LiloBackend.sln ./
COPY src/Lilo.Domain/Lilo.Domain.csproj src/Lilo.Domain/
COPY src/Lilo.Infrastructure/Lilo.Infrastructure.csproj src/Lilo.Infrastructure/
COPY src/Lilo.Api/Lilo.Api.csproj src/Lilo.Api/
COPY tests/Lilo.Api.Tests/Lilo.Api.Tests.csproj tests/Lilo.Api.Tests/
RUN dotnet restore LiloBackend.sln
COPY . .
RUN dotnet test LiloBackend.sln --configuration Release --no-restore
RUN dotnet publish src/Lilo.Api/Lilo.Api.csproj -c Release -o /app/publish /p:UseAppHost=false

FROM mcr.microsoft.com/dotnet/aspnet:10.0 AS final
WORKDIR /app
ENV ASPNETCORE_URLS=http://+:8080
EXPOSE 8080
COPY --from=build /app/publish .
ENTRYPOINT ["dotnet", "Lilo.Api.dll"]
