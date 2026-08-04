.PHONY: build-x86 build-arm64 build-all push push-dockerhub push-acr-sinqia push-acr-crtooling push-all-registries all

# Build Vars
IMAGENAME=dfsrj/evtshoot
VERSION=1.0.0

# Registries
DOCKERHUB_IMAGE=dfsrj/evtshoot
ACR_SINQIA_IMAGE=sinqia.azurecr.io/infra/container/evtshoot
ACR_CRTOOLING_IMAGE=crtoolingdhp.azurecr.io/infra/container/evtshoot

.DEFAULT_GOAL := all

build-x86:
	    @docker build --platform linux/amd64 -t ${IMAGENAME}:${VERSION} .
build-arm64:
		@docker build --platform linux/arm64 -t ${IMAGENAME}:${VERSION} .
build-all:
		@docker buildx build --platform linux/amd64,linux/arm64 --output "type=image,push=false" --file ./Dockerfile .
push:
	 	@docker push ${IMAGENAME}:${VERSION}

# Push só pro Docker Hub (buildx multi-arch)
push-dockerhub:
		@docker buildx build --platform linux/amd64,linux/arm64 \
			--output "type=image,push=true" \
			--file ./Dockerfile \
			--tag ${DOCKERHUB_IMAGE}:${VERSION} \
			--tag ${DOCKERHUB_IMAGE}:latest .

# Push pro ACR SINQIA (requer `az acr login --name sinqia` antes)
push-acr-sinqia:
		@docker buildx build --platform linux/amd64,linux/arm64 \
			--output "type=image,push=true" \
			--file ./Dockerfile \
			--tag ${ACR_SINQIA_IMAGE}:${VERSION} \
			--tag ${ACR_SINQIA_IMAGE}:latest .

# Push pro ACR crtoolingdhp (requer `az acr login --name crtoolingdhp` antes)
push-acr-crtooling:
		@docker buildx build --platform linux/amd64,linux/arm64 \
			--output "type=image,push=true" \
			--file ./Dockerfile \
			--tag ${ACR_CRTOOLING_IMAGE}:${VERSION} \
			--tag ${ACR_CRTOOLING_IMAGE}:latest .

# Push pros 3 registries de uma vez (requer az acr login nos 2 ACR antes)
push-all-registries:
		@docker buildx build --platform linux/amd64,linux/arm64 \
			--output "type=image,push=true" \
			--file ./Dockerfile \
			--tag ${DOCKERHUB_IMAGE}:${VERSION} \
			--tag ${DOCKERHUB_IMAGE}:latest \
			--tag ${ACR_SINQIA_IMAGE}:${VERSION} \
			--tag ${ACR_SINQIA_IMAGE}:latest \
			--tag ${ACR_CRTOOLING_IMAGE}:${VERSION} \
			--tag ${ACR_CRTOOLING_IMAGE}:latest .

all: build-all push
