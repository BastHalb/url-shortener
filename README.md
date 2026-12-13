# URL Shortener

A small ASP.NET Core 10 API to create short links and store them in Postgres.
A `GET /{code}` request redirects to the original URL and increments a click counter, so persistence is easy to see.

- Swagger UI at `/swagger`
- PostgreSQL via EF Core (with a checked-in migration)
- One entity, four link endpoints, one redirect endpoint
- Two Dockerfiles: a naively written one and an optimized one

## Endpoints

| Method | Path | Description |
|---|---|---|
| `POST` | `/api/links` | Create a short link |
| `GET` | `/api/links` | List all short links |
| `GET` | `/api/links/{code}` | Get one short link |
| `DELETE` | `/api/links/{code}` | Delete a short link |
| `GET` | `/{code}` | Redirect to the original URL (HTTP 302) |
| `GET` | `/healthz` | App + database health |

Two links are seeded on first start: `/dotnet` and `/docker`.

## Project layout

```text
url-shortener/
├── Program.cs                     # app setup, Swagger, startup migration + seed
├── Endpoints/LinkEndpoints.cs     # all endpoints
├── Models/ShortLink.cs
├── Contracts/LinkContracts.cs     # request/response records
├── Data/
│   ├── ShortLinkDbContext.cs
│   ├── ShortLinkDbContextFactory.cs  # for `dotnet ef`
│   └── Migrations/
└── .env.example
```

## Docker

| File | Purpose |
|---|---|
| `Dockerfile.inefficient` | Naive single-stage build (SDK image, root user, poor layer caching) |
| `Dockerfile` | Optimized multi-stage build (ASP.NET runtime image, non-root user, cached restore) |
| `compose.yaml` | Starts the API and PostgreSQL 17 |
| `.github/workflows/docker-publish.yml` | CI/CD: Trivy scan of the backend, builds and pushes the image to `ghcr.io`, Trivy container scan, SBOM (CycloneDX) and signed SBOM attestation |

Verify the SBOM attestation of the published image (GitHub CLI):

```bash
gh attestation verify oci://ghcr.io/basthalb/url-shortener:latest --owner BastHalb --predicate-type https://cyclonedx.org/bom
```

```bash
cp .env.example .env              # optional, change the DB password
docker compose up -d --build      # API on http://localhost:8080, Swagger on /swagger
docker compose down               # stop (add -v to also delete the database volume)

# Compare both images
docker build -f Dockerfile.inefficient -t url-shortener:inefficient .
docker build -t url-shortener:optimized .
docker images url-shortener
```

## Requirements

Docker with Compose v2 (the `docker compose` command). To run the
API outside Docker you need the .NET 10 SDK and a PostgreSQL 17 instance.