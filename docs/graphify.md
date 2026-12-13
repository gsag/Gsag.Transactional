# Graphify — Configuração e Uso

Este documento descreve como instalar e executar o Graphify para gerar o grafo de arquitetura da biblioteca `Gsag.Transactional.Core`.

## Escopo

O grafo representa **apenas o código da biblioteca** (`src/`), excluindo `docs/`, `tests/` e `samples/`.

- `.graphifyignore`: define as pastas excluídas
- `graphify-out/`: contém os artefatos gerados (não versionados pelo Git)
- Raiz do grafo: `src`

## Pré-requisitos

### 1. `uv`

O Graphify é instalado via `uv tool`. Verifique se o `uv` está disponível:

```powershell
uv --version
```

Se não estiver instalado, baixe de: https://docs.astral.sh/uv/

### 2. Microsoft C++ Build Tools (apenas Windows)

O pacote `graphifyy` depende de `tree-sitter`, que requer compilação nativa C. No Windows, os **Microsoft C++ Build Tools** devem estar instalados antes de instalar o Graphify.

Baixe de: https://visualstudio.microsoft.com/visual-cpp-build-tools/

Durante a instalação, selecione a workload **"C++ build tools"** (ou `Microsoft.VisualStudio.Workload.VCTools`).

## Instalação

Execute, a partir da raiz do repositório:

```powershell
uv tool install graphifyy
```

Verifique a instalação:

```powershell
graphify --version
```

## Geração do Grafo

### 1. Extrair o grafo estrutural da biblioteca

```powershell
graphify extract src --code-only --force --no-viz --out .
```

Isso gera `graphify-out/graph.json` na raiz do repositório.

### 2. Gerar a visualização HTML interativa

```powershell
graphify export html
```

### 3. Medir a redução estimada de tokens

```powershell
graphify benchmark graphify-out\graph.json
```

## Resumo dos comandos

| Objetivo | Comando |
|----------|---------|
| Instalar Graphify | `uv tool install graphifyy` |
| Extrair grafo da biblioteca | `graphify extract src --code-only --force --no-viz --out .` |
| Re-extrair após mudanças no source | Mesmo comando acima |
| Visualização HTML interativa | `graphify export html` |
| Benchmark de tokens | `graphify benchmark graphify-out\graph.json` |
| Grafo direcionado (fluxo de chamadas) | `graphify extract src --code-only --directed --force --no-viz --out .` |

## Arquivos relevantes

| Arquivo | Propósito |
|---------|-----------|
| `.graphifyignore` | Exclui `docs/`, `tests/`, `samples/` do escopo do Graphify |
| `.gitignore` | Ignora `graphify-out/*` (artefatos gerados) |
| `graphify-out/` | Artefatos gerados pelo Graphify (não versionados) |

## Notas

- O grafo não direcionado (padrão) é preferido para clusterização comunitária e exploração arquitetônica ampla.
- Use `--directed` para um grafo separado ao rastrear direção de chamadas ou dependências.
- Os valores de benchmark estimam o contexto necessário por travessia de grafo versus carregamento do corpus diretamente; **não são medições de billing de API**.
- Os artefatos em `graphify-out/` não devem ser commitados no Git.
