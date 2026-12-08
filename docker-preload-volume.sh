#!/usr/bin/env bash
set -euo pipefail

IMAGE="alpine:latest"
APPEND_DATA=0
FOLDER=""
VOLUME=""

show_help() {
  local script_name
  script_name="$(basename "$0")"
  cat <<EOF
Usage: ${script_name} -f <folder> -v <volume> [-a]

Creates and populates a Docker volume with a local directory's contents,
without building an intermediate Docker image. The resulting volume can be
declared as external in Docker Compose or mounted directly by containers.

Options:
  -f <folder>  Source directory whose contents will be copied (required)
  -v <volume>  Target Docker volume name (required)
  -a           Append/overwrite data if the volume already exists
  -h           Show this help message
EOF
}

if [[ $# -eq 0 ]]; then
  show_help >&2
  exit 1
fi

while getopts ":hf:v:a" opt; do
  case "${opt}" in
    h)
      show_help
      exit 0
      ;;
    f)
      FOLDER="${OPTARG}"
      ;;
    v)
      VOLUME="${OPTARG}"
      ;;
    a)
      APPEND_DATA=1
      ;;
    :)
      echo "Error: Option -${OPTARG} requires an argument." >&2
      show_help >&2
      exit 1
      ;;
    \?)
      echo "Error: Unknown option -${OPTARG}." >&2
      show_help >&2
      exit 1
      ;;
  esac
done

shift $((OPTIND - 1))

if [[ $# -gt 0 ]]; then
  echo "Error: Unexpected positional argument(s): $*" >&2
  show_help >&2
  exit 1
fi

if [[ -z "${FOLDER}" ]]; then
  echo "Error: Missing required option -f <folder>." >&2
  show_help >&2
  exit 1
fi

if [[ -z "${VOLUME}" ]]; then
  echo "Error: Missing required option -v <volume>." >&2
  show_help >&2
  exit 1
fi

if [[ ! -d "${FOLDER}" || ! -r "${FOLDER}" ]]; then
  echo "Error: '${FOLDER}' is not a readable directory. Check the path and permissions." >&2
  exit 1
fi

if ! command -v docker >/dev/null 2>&1; then
  echo "Error: 'docker' command not found in PATH." >&2
  exit 1
fi

if ! command -v tar >/dev/null 2>&1; then
  echo "Error: 'tar' command not found in PATH." >&2
  exit 1
fi

if ! docker info >/dev/null 2>&1; then
  echo "Error: Docker daemon is not running or not accessible." >&2
  exit 1
fi

if docker volume inspect "${VOLUME}" >/dev/null 2>&1; then
  if (( APPEND_DATA == 1 )); then
    echo "Volume '${VOLUME}' already exists. Appending data to its contents."
  else
    echo "Error: Volume '${VOLUME}' already exists. Remove it or pass -a to append." >&2
    exit 1
  fi
else
  echo "Creating volume '${VOLUME}'..."
  docker volume create "${VOLUME}" >/dev/null
fi

if ! docker image inspect "${IMAGE}" >/dev/null 2>&1; then
  docker pull "${IMAGE}"
fi

echo "Populating volume '${VOLUME}' from '${FOLDER}'..."
tar -C "${FOLDER}" -cf - . \
  | docker run --rm -i --volume "${VOLUME}:/dest" "${IMAGE}" \
    tar -C /dest -xvf - --overwrite
echo "Done."
