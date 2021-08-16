#!/bin/bash

show_help() {
  printf "Usage: ./$(basename "$0") -f <folder-to-copy> -v <volume-name>\n"

  printf "\n"

  printf "Creates and populates a Docker volume with a folder's contents.\n"
  printf "Skips creating it through a Dockerfile.\n"
  printf "Volume can be declared as external in a docker-compose and used by containers.\n"

  printf "\n"

  printf "Options:\n"
  printf " -h \t Shows this message\n"
  printf " -a \t Sets it to APPEND data to an already created volume\n"
}

APPEND_DATA=0
FOLDER=""
VOLUME=""

if [ "$#" -lt 3 ]; then
  show_help
  exit 1
fi

while getopts "h?f:v:a" OPTION
do
  case $OPTION in
    h|\?)
      show_help
      exit 0
      ;;
    f)
      FOLDER=${OPTARG}
      ;;
    v)
      VOLUME=${OPTARG}
      ;;
    a|add)
      APPEND_DATA=1
      ;;
  esac
done

if [[ ! -d ${FOLDER} ]]
then
  echo "${FOLDER} is not a valid directory or is unaccessible. Check your path and permissions."
  exit 1
fi

if [ -z "${VOLUME}" ];
then
  echo "Error: no volume identififer provided ${VOLUME}"
  exit 1
fi

if ! docker volume inspect "${VOLUME}" &>/dev/null
then
  docker volume create "${VOLUME}" &>/dev/null
else
  if (($APPEND_DATA == 0))
  then
    echo "Volume ${VOLUME} already exists. Data will be appended to the contents."
  else
    echo "Volume ${VOLUME} already exists. Remove it or set the --add flag. Exiting..."
    exit 1
  fi
fi

if ! docker inspect alpine:latest &>/dev/null
then
  docker pull alpine:latest
fi

tar --directory="${FOLDER}" --create --file=- . | docker run --rm --interactive --volume "${VOLUME}":/"${FOLDER}" alpine tar --directory="${FOLDER}" -xv --overwrite --file=-
