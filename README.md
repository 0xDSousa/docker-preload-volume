<p align="center">
  <img src="assets/banner.svg" alt="Docker Preload Volume — Populate named Docker volumes from a local folder" width="100%" />
</p>

Creates and populates a Docker volume from a local directory without building an intermediate Dockerfile or image. The resulting volume can be declared as `external` in Docker Compose or mounted directly by containers.

## Background

Originally created while working at qubIT to support a Bash-based Docker orchestration workflow, where services needed pre-populated named volumes without maintaining separate builder images or bind-mounting host paths directly.

## Prerequisites

- `bash`
- `tar`
- Docker CLI with access to a running Docker daemon (pulls `alpine:latest` if not already cached locally)

## Usage

```bash
git clone https://github.com/0xDSousa/docker-preload-volume.git
cd docker-preload-volume
chmod +x docker-preload-volume.sh
./docker-preload-volume.sh -f <folder> -v <volume> [-a]
```

### Options

| Flag | Description |
| --- | --- |
| `-f <folder>` | Source directory whose contents will be copied into the volume (required). |
| `-v <volume>` | Target Docker volume name (required). |
| `-a` | Append/overwrite data if the volume already exists. Without `-a`, the script exits with an error if the volume already exists. |
| `-h` | Display the help message and exit. |

### Examples

Create a new volume named `app-config` and populate it from `./config`:

```bash
./docker-preload-volume.sh -f ./config -v app-config
```

Append or overwrite files in an existing volume:

```bash
./docker-preload-volume.sh -f ./extra-config -v app-config -a
```

## Using with Docker Compose

Once populated, declare the volume as `external` in your `compose.yml` / `docker-compose.yml`:

```yaml
services:
  app:
    image: nginx:alpine
    volumes:
      - app-config:/etc/app:ro

volumes:
  app-config:
    external: true
```

## How It Works

1. Validates input flags, source directory readability, and Docker daemon connectivity.
2. Creates the target volume if it does not exist (or verifies `-a` was provided when it already exists).
3. Streams the contents of `<folder>` with `tar` over `stdin` into a temporary `--rm` `alpine:latest` container that extracts directly into the mounted volume.

> [!NOTE]
> `tar` preserves numeric file ownership (UID/GID) from `<folder>` inside the volume. If your target container runs as a specific non-root user, ensure the source directory permissions match.

## License

This project is licensed under the MIT License — see [LICENSE](LICENSE) for details.
