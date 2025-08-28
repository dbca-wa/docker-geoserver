#!/bin/bash

env="$1"
debug="False"

if [[ "$env" = "prod" ]]; then
  tag="2.27"
  debug="False"
elif [[ "$env" = "uat" ]]; then
	tag="2.27.latest"
  debug="True"
elif [[ "$env" = "dev" ]]; then
	tag="2.27.dev"
  debug="True"
elif [[ "$env" = "" ]]; then
    echo "Please choose the environment where the image will be running? release , uat or dev"
    exit 1
else
    echo "Only release, uat and dev environment are supported."
    exit 1
fi

echo "Begin to build geoserver with tag '${tag}' for '$env' environment"


docker image build -t ghcr.io/dbca-wa/docker-geoserver:${tag} -f Dockerfile .
if [[ $? -ne 0 ]]; then
  echo "Build docker image failed"
  exit 1
fi

pass show docker-credential-helpers/Z2l0aHViLmNvbQ==/rockychen-dpaw | docker login ghcr.io -u rockychen-dpaw --password-stdin
    
docker push ghcr.io/dbca-wa/docker-geoserver:${tag}
if [[ $? -ne 0 ]]; then
	echo "Failed to push image to docker hub"
	exit 1
fi
echo "Succeed to publish image(dbcawa/docker-geoserver:${tag}) to docker hub"

