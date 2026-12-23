set shell := ["bash", "-euo", "pipefail", "-c"]

csv := "data/oportunidades.csv"
cli := "uv run sigitec-oportunidades"

# Lista as receitas
[private]
default:
    @just --list --unsorted

# ── Ambiente ─────────────────────────────────────────────────────────────────

# Instala/atualiza as dependências de desenvolvimento no .venv (não baixa oportunidades)
[group('ambiente')]
install:
    uv sync

# Instala os hooks do prek no git (pre-commit e pre-push)
[group('ambiente')]
pre-commit-install:
    uv run prek install

# Remove caches e artefatos de build (mantém .venv)
[group('ambiente')]
clean:
    rm -rf dist build _site .pytest_cache .ruff_cache
    find . -path ./.venv -prune -o -type d -name __pycache__ -exec rm -rf {} +

# ── Dados ────────────────────────────────────────────────────────────────────

# Baixa as oportunidades para data/oportunidades.csv (o mesmo que o GitHub Actions faz toda semana)
[group('dados')]
update-data *args:
    {{ cli }} --csv {{ csv }} sync {{ args }}

# Roda o CLI, ex.: just run search --open
[group('dados')]
run *args:
    {{ cli }} {{ args }}

# ── Qualidade ────────────────────────────────────────────────────────────────

# Formata o código e corrige o que o ruff consegue
[group('qualidade')]
format:
    uv run ruff format
    uv run ruff check --fix

# Lint: ruff (estilo/erros) e ty (tipos)
[group('qualidade')]
lint:
    uv run ruff format --check
    uv run ruff check
    uv run ty check

# Roda os testes
[group('qualidade')]
test *args:
    uv run pytest {{ args }}

# Lint + testes (o que a CI deveria rodar)
[group('qualidade')]
check: lint test

# Roda os hooks do prek em todos os arquivos (ou: just pre-commit --files X)
[group('qualidade')]
pre-commit *args="--all-files":
    uv run prek run {{ args }}

# ── Site e pacote ────────────────────────────────────────────────────────────

# Monta o site estático em _site/ (site/ + CSV + feed RSS), como no deploy do GitHub Pages
[group('site e pacote')]
site-build:
    rm -rf _site
    mkdir -p _site
    cp -r site/. _site/
    cp {{ csv }} _site/oportunidades.csv
    {{ cli }} --csv {{ csv }} feed -o _site/feed.xml

# Monta e serve o site em http://localhost:8000
[group('site e pacote')]
site port="8000": site-build
    uv run python -m http.server {{ port }} --directory _site

# Gera wheel e sdist em dist/
[group('site e pacote')]
build:
    uv build
