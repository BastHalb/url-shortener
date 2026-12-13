# =============================================================================
# OPTIMIERTES Dockerfile – Multi-Stage-Build
#
# Bauen:   docker build -t url-shortener:optimized .
# =============================================================================

# ---------- Stage 1: Build (SDK) ---------------------------------------------
# Wird nur zum Kompilieren gebraucht und landet NICHT im fertigen Image.
FROM mcr.microsoft.com/dotnet/sdk:10.0 AS build
WORKDIR /src

# Zuerst NUR die Projektdatei (+ global.json) kopieren und Pakete wiederherstellen.
# Dieser Layer bleibt im Cache, solange sich die Abhängigkeiten nicht ändern –
# eine Code-Änderung in Program.cs löst also keinen neuen NuGet-Download aus.
COPY UrlShortener.csproj global.json ./
RUN dotnet restore

# Danach den restlichen Quellcode kopieren (.dockerignore hält bin/, obj/, .env … fern)
# und in einem Schritt veröffentlichen. --no-restore: Pakete sind schon da.
# UseAppHost=false: keine native Start-Datei, wir starten mit "dotnet UrlShortener.dll".
COPY . .
RUN dotnet publish UrlShortener.csproj -c Release -o /app/publish --no-restore /p:UseAppHost=false

# ---------- Stage 2: Runtime (nur ASP.NET Runtime) ---------------------------
# Deutlich kleiner als das SDK-Image, enthält keinen Compiler und keinen Quellcode.
FROM mcr.microsoft.com/dotnet/aspnet:10.0 AS final
WORKDIR /app

# Nur die fertigen Build-Artefakte aus Stage 1 übernehmen.
COPY --from=build /app/publish .

# Die offiziellen .NET-Images bringen einen Nicht-root-User "app" mit
# (UID in $APP_UID). Port 8080 ist in diesen Images bereits der Standard.
USER $APP_UID
EXPOSE 8080

ENTRYPOINT ["dotnet", "UrlShortener.dll"]
