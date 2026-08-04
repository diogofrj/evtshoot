#!/bin/bash

echo "=== Guia para Configurar Secrets do GitHub Actions ==="
echo

echo "1. DOCKER_USER e DOCKER_PASSWORD (Docker Hub)"
echo "---------------------------------------------------"
echo "DOCKER_USER: Seu nome de usuário do Docker Hub"
echo "DOCKER_PASSWORD: Sua senha ou Access Token do Docker Hub"
echo
echo "Para criar um Access Token no Docker Hub:"
echo "1. Acesse: https://hub.docker.com/settings/security"
echo "2. Clique em 'New Access Token'"
echo "3. Dê um nome descritivo (ex: 'github-actions-evtshoot')"
echo "4. Selecione permissões 'Read, Write, Delete'"
echo "5. Copie o token gerado"
echo

echo "2. GHCR_USER e GHCR_TOKEN (GitHub Container Registry)"
echo "-----------------------------------------------------"
echo "GHCR_USER: Seu nome de usuário do GitHub"
echo "GHCR_TOKEN: Personal Access Token do GitHub"
echo
echo "Para criar um PAT no GitHub:"
echo "1. Acesse: https://github.com/settings/tokens"
echo "2. Clique em 'Generate new token' > 'Generate new token (classic)'"
echo "3. Selecione os escopos:"
echo "   - write:packages"
echo "   - read:packages"
echo "   - repo (se o repositório for privado)"
echo "4. Clique em 'Generate token'"
echo "5. Copie o token gerado"
echo

echo "3. Como configurar os Secrets no GitHub"
echo "---------------------------------------"
echo "1. Vá para o seu repositório no GitHub"
echo "2. Clique em 'Settings' > 'Secrets and variables' > 'Actions'"
echo "3. Clique em 'New repository secret'"
echo "4. Adicione os seguintes secrets:"
echo "   - Nome: DOCKER_USER, Valor: [seu usuário Docker Hub]"
echo "   - Nome: DOCKER_PASSWORD, Valor: [seu token Docker Hub]"
echo "   - Nome: GHCR_USER, Valor: [seu usuário GitHub]"
echo "   - Nome: GHCR_TOKEN, Valor: [seu PAT GitHub]"
echo

echo "4. Comandos para testar localmente"
echo "----------------------------------"
echo "# Fazer login no Docker Hub"
echo "docker login -u \$DOCKER_USER"
echo
echo "# Fazer login no GitHub Container Registry"
echo "echo \$GHCR_TOKEN | docker login ghcr.io -u \$GHCR_USER --password-stdin"
echo
echo "# Build local"
echo "make build-x86"
echo
echo "# Build multi-arquitetura"
echo "make build-all"
echo

echo "5. Workflow do GitHub Actions"
echo "-----------------------------"
echo "O workflow já está configurado em .github/workflows/release-buildx.yml"
echo "Ele será executado automaticamente quando você criar uma tag de versão"
echo "Exemplo: git tag v1.0.0 && git push origin v1.0.0"
echo

echo "6. Push manual para os ACR (SINQIA e crtoolingdhp, subscription DHP)"
echo "------------------------------------------------------------------"
echo "Ainda não há automação de CI pros ACR (fica pra quando o repo for"
echo "movido pra org Evertec com runner dedicado + service principal)."
echo "Por enquanto, publique manualmente usando sua conta Azure (Contributor na sub DHP):"
echo
echo "# Login em cada ACR"
echo "az login"
echo "az acr login --name sinqia"
echo "az acr login --name crtoolingdhp"
echo
echo "# Build + push multi-arch pra cada ACR"
echo "make push-acr-sinqia"
echo "make push-acr-crtooling"
echo
echo "# Ou pros 3 registries (Docker Hub + 2 ACR) de uma vez"
echo "make push-all-registries"
echo

echo "=== Comandos prontos para copiar ==="
echo "# 1. Clonar o repositório (se ainda não fez)"
echo "git clone https://github.com/dfsrj/evtshoot.git"
echo "cd evtshoot"
echo
echo "# 2. Fazer alterações e commit"
echo "git add ."
echo "git commit -m \"Adiciona kcat, redis-cli, psql e sqlcmd\""
echo "git push origin main"
echo
echo "# 3. Criar tag de versão e push"
echo "git tag v1.0.0"
echo "git push origin v1.0.0"
echo
echo "# 4. Build e push manual (opcional)"
echo "make build-x86"
echo "docker push dfsrj/evtshoot:1.0.0"
