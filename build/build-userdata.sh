#!/bin/bash
# user-data: build ToDoAI image and push to ECR, log to /var/log/todoai-build.log
exec > /var/log/todoai-build.log 2>&1
set -x
REGION="eu-north-1"
REGISTRY="077670310539.dkr.ecr.eu-north-1.amazonaws.com"

dnf install -y docker git
systemctl enable --now docker

rm -rf /opt/ToDoAI
git clone --depth 1 https://github.com/macnaer/ToDoAI /opt/ToDoAI
cd /opt/ToDoAI

docker build -t todoai . || { echo BUILD_FAIL; exit 1; }

aws ecr get-login-password --region "$REGION" | docker login --username AWS --password-stdin "$REGISTRY" || { echo BUILD_FAIL; exit 1; }
docker tag todoai:latest "$REGISTRY/todoai:latest"
docker push "$REGISTRY/todoai:latest" || { echo BUILD_FAIL; exit 1; }

echo BUILD_OK
