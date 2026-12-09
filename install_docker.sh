#!/bin/bash

set -e

apt-get update && apt-get install -y curl

curl -fsSL https://get.docker.com | sh

systemctl enable --now docker

docker --version && docker compose version
