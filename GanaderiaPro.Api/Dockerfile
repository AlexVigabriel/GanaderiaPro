# Imagen de la API para desplegar (Render u otro host con Docker).
# Se construye desde la raíz del repositorio:
#   docker build -f GanaderiaPro.Api/Dockerfile -t ganaderiapro-api .

FROM mcr.microsoft.com/dotnet/sdk:10.0 AS compilacion
WORKDIR /src

# Primero solo los proyectos, para reutilizar la caché del restore.
COPY GanaderiaPro.Domain/GanaderiaPro.Domain.csproj GanaderiaPro.Domain/
COPY GanaderiaPro.Application/GanaderiaPro.Application.csproj GanaderiaPro.Application/
COPY GanaderiaPro.Infrastructure/GanaderiaPro.Infrastructure.csproj GanaderiaPro.Infrastructure/
COPY GanaderiaPro.Api/GanaderiaPro.Api.csproj GanaderiaPro.Api/
RUN dotnet restore GanaderiaPro.Api/GanaderiaPro.Api.csproj

COPY GanaderiaPro.Domain/ GanaderiaPro.Domain/
COPY GanaderiaPro.Application/ GanaderiaPro.Application/
COPY GanaderiaPro.Infrastructure/ GanaderiaPro.Infrastructure/
COPY GanaderiaPro.Api/ GanaderiaPro.Api/
RUN dotnet publish GanaderiaPro.Api/GanaderiaPro.Api.csproj -c Release -o /app --no-restore

FROM mcr.microsoft.com/dotnet/aspnet:10.0
WORKDIR /app
COPY --from=compilacion /app .

# El host indica el puerto en la variable PORT (Render usa 10000).
ENV PORT=8080
CMD ["sh", "-c", "ASPNETCORE_URLS=http://0.0.0.0:${PORT} exec dotnet GanaderiaPro.Api.dll"]
