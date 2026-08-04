#!/bin/bash

# Script para automatizar o processo de versionamento do netshoot

set -e

# Cores para output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Função para mostrar ajuda
show_help() {
    echo "Uso: $0 [OPÇÕES] VERSÃO"
    echo
    echo "VERSÃO deve estar no formato semver (ex: 1.0.0, 1.2.3-beta, 2.0.0-rc1)"
    echo
    echo "Opções:"
    echo "  -h, --help     Mostra esta ajuda"
    echo "  -f, --force    Força a criação da tag mesmo se já existir"
    echo "  -d, --dry-run  Executa sem fazer alterações reais"
    echo "  -b, --build    Faz build local antes do push"
    echo
    echo "Exemplos:"
    echo "  $0 1.0.0                    # Cria versão 1.0.0"
    echo "  $0 --build 1.0.1           # Build local + versionamento"
    echo "  $0 --dry-run 2.0.0         # Simula o processo"
    echo "  $0 --force 1.0.0-hotfix    # Força recriação da tag"
}

# Variáveis padrão
FORCE=false
DRY_RUN=false
BUILD=false
VERSION=""

# Parse dos argumentos
while [[ $# -gt 0 ]]; do
    case $1 in
        -h|--help)
            show_help
            exit 0
            ;;
        -f|--force)
            FORCE=true
            shift
            ;;
        -d|--dry-run)
            DRY_RUN=true
            shift
            ;;
        -b|--build)
            BUILD=true
            shift
            ;;
        -*)
            echo -e "${RED}Opção desconhecida: $1${NC}"
            show_help
            exit 1
            ;;
        *)
            if [[ -z "$VERSION" ]]; then
                VERSION="$1"
            else
                echo -e "${RED}Muitos argumentos. Versão já definida como: $VERSION${NC}"
                exit 1
            fi
            shift
            ;;
    esac
done

# Verificar se a versão foi fornecida
if [[ -z "$VERSION" ]]; then
    echo -e "${RED}Erro: Versão não fornecida${NC}"
    show_help
    exit 1
fi

# Validar formato da versão (semver básico)
if ! [[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+(-[a-zA-Z0-9\-]+)?$ ]]; then
    echo -e "${YELLOW}Aviso: Versão '$VERSION' pode não seguir semver padrão${NC}"
    read -p "Continuar mesmo assim? (y/N): " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        exit 1
    fi
fi

# Prefixar com 'v' se não estiver presente
if [[ ! "$VERSION" =~ ^v ]]; then
    TAG_VERSION="v$VERSION"
else
    TAG_VERSION="$VERSION"
fi

echo -e "${BLUE}=== evtshoot Release Manager ===${NC}"
echo -e "${BLUE}Versão: $TAG_VERSION${NC}"
echo

# Verificar se estamos em um repositório git
if ! git rev-parse --git-dir > /dev/null 2>&1; then
    echo -e "${RED}Erro: Não está em um repositório git${NC}"
    exit 1
fi

# Verificar se há mudanças não commitadas
if ! git diff-index --quiet HEAD --; then
    echo -e "${YELLOW}Aviso: Há mudanças não commitadas${NC}"
    git status --porcelain
    echo
    read -p "Fazer commit automático das mudanças? (y/N): " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        if [[ "$DRY_RUN" == "false" ]]; then
            git add .
            git commit -m "Release $TAG_VERSION: atualizações finais"
        else
            echo -e "${YELLOW}[DRY-RUN] git add . && git commit -m 'Release $TAG_VERSION: atualizações finais'${NC}"
        fi
    else
        echo -e "${RED}Commit as mudanças antes de continuar${NC}"
        exit 1
    fi
fi

# Verificar se a tag já existe
if git rev-parse "$TAG_VERSION" >/dev/null 2>&1; then
    if [[ "$FORCE" == "false" ]]; then
        echo -e "${RED}Erro: Tag $TAG_VERSION já existe${NC}"
        echo "Use --force para sobrescrever"
        exit 1
    else
        echo -e "${YELLOW}Tag $TAG_VERSION já existe, será sobrescrita${NC}"
        if [[ "$DRY_RUN" == "false" ]]; then
            git tag -d "$TAG_VERSION"
            git push origin ":refs/tags/$TAG_VERSION" 2>/dev/null || true
        else
            echo -e "${YELLOW}[DRY-RUN] git tag -d $TAG_VERSION${NC}"
            echo -e "${YELLOW}[DRY-RUN] git push origin :refs/tags/$TAG_VERSION${NC}"
        fi
    fi
fi

# Atualizar versão no Makefile
echo -e "${BLUE}Atualizando Makefile...${NC}"
if [[ "$DRY_RUN" == "false" ]]; then
    sed -i "s/VERSION=.*/VERSION=$VERSION/" Makefile
    git add Makefile
    git commit -m "Bump version to $VERSION" || true
else
    echo -e "${YELLOW}[DRY-RUN] Atualizaria VERSION=$VERSION no Makefile${NC}"
fi

# Build local se solicitado
if [[ "$BUILD" == "true" ]]; then
    echo -e "${BLUE}Fazendo build local...${NC}"
    if [[ "$DRY_RUN" == "false" ]]; then
        make build-x86
    else
        echo -e "${YELLOW}[DRY-RUN] make build-x86${NC}"
    fi
fi

# Fazer push das mudanças
CURRENT_BRANCH=$(git rev-parse --abbrev-ref HEAD)
echo -e "${BLUE}Fazendo push das mudanças (branch $CURRENT_BRANCH)...${NC}"
if [[ "$DRY_RUN" == "false" ]]; then
    git push origin "$CURRENT_BRANCH"
else
    echo -e "${YELLOW}[DRY-RUN] git push origin $CURRENT_BRANCH${NC}"
fi

# Criar e fazer push da tag
echo -e "${BLUE}Criando tag $TAG_VERSION...${NC}"
if [[ "$DRY_RUN" == "false" ]]; then
    git tag -a "$TAG_VERSION" -m "Release $TAG_VERSION"
    git push origin "$TAG_VERSION"
else
    echo -e "${YELLOW}[DRY-RUN] git tag -a $TAG_VERSION -m 'Release $TAG_VERSION'${NC}"
    echo -e "${YELLOW}[DRY-RUN] git push origin $TAG_VERSION${NC}"
fi

echo
echo -e "${GREEN}✅ Release $TAG_VERSION criado com sucesso!${NC}"
echo
echo -e "${BLUE}Próximos passos:${NC}"
echo "1. O GitHub Actions será disparado automaticamente"
echo "2. Verifique o progresso em: https://github.com/dfsrj/evtshoot/actions"
echo "3. As imagens serão publicadas automaticamente em:"
echo "   - Docker Hub: dfsrj/evtshoot:$VERSION"
echo "   - GHCR: ghcr.io/dfsrj/evtshoot:$VERSION"
echo "4. Publique manualmente nos ACR (ainda não automatizado no CI):"
echo "   az acr login --name sinqia && make push-acr-sinqia"
echo "   az acr login --name crtoolingdhp && make push-acr-crtooling"
echo
echo -e "${BLUE}Para usar a nova versão:${NC}"
echo "docker pull dfsrj/evtshoot:$VERSION"
echo "kubectl run debug --rm -it --image=dfsrj/evtshoot:$VERSION -- /bin/zsh"
