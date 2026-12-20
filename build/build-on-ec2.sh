#!/bin/bash
# =============================================================================
# Build the ToDoAI Docker image on EC2 and push it to Amazon ECR.
# This script runs ON the build EC2 instance (Amazon Linux 2023),
# executed remotely via AWS SSM Session Manager (send-command).
# =============================================================================
set -euo pipefail

REGION="eu-north-1"
REPO_NAME="todoai"
GIT_REPO="https://github.com/macnaer/ToDoAI"
WORKDIR="/opt/ToDoAI"

ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
REGISTRY="${ACCOUNT_ID}.dkr.ecr.${REGION}.amazonaws.com"
IMAGE_URI="${REGISTRY}/${REPO_NAME}"

echo "== [1/6] Installing Docker and git =="
dnf install -y docker git
systemctl enable --now docker

echo "== [2/6] Cloning application source =="
rm -rf "${WORKDIR}"
git clone --depth 1 "${GIT_REPO}" "${WORKDIR}"
cd "${WORKDIR}"

echo "== [3/6] Building Docker image =="
docker build -t "${REPO_NAME}" .

echo "== [4/6] Logging in to Amazon ECR =="
aws ecr get-login-password --region "${REGION}" | docker login --username AWS --password-stdin "${REGISTRY}"

echo "== [5/6] Tagging image =="
docker tag "${REPO_NAME}:latest" "${IMAGE_URI}:latest"

echo "== [6/6] Pushing image to ECR =="
docker push "${IMAGE_URI}:latest"

echo "== DONE. Images in local Docker: =="
docker images
