# AI Dashboard Canvas Agent — Docker packaging of the awesome-llm-apps demo
# Upstream (Apache-2.0): https://github.com/Shubhamsaboo/awesome-llm-apps
#   generative_ui_agents/ai-dashboard-canvas-agent
#
# Combined image: Next.js frontend (:3000) + Google ADK/FastAPI agent (:8000).
# The entrypoint starts the agent in the background and serves the frontend in
# the foreground; the frontend proxies chat to the agent via AGENT_URL.

# ── Stage 1: Build Next.js frontend ───────────────────────────────────────────
FROM node:20-slim AS frontend

WORKDIR /app

# Upstream ships a pnpm lockfile (lockfileVersion 9.0). Install with pnpm and the
# FROZEN lockfile so the exact, mutually-compatible dependency versions upstream
# validated are used (plain `npm install` resolves newer `^`-ranged versions of
# @copilotkit/runtime vs @ag-ui/client that break the build's type-check).
RUN npm install -g pnpm@9

COPY package.json pnpm-lock.yaml ./
# --ignore-scripts skips the "postinstall" hook that would bootstrap the Python
# agent venv (the agent deps are installed separately in stage 2 via pip).
# --node-linker=hoisted yields a flat node_modules (like npm), robust to
# cross-stage COPY and to `next start` at runtime.
RUN pnpm install --frozen-lockfile --ignore-scripts --node-linker=hoisted

COPY src/ ./src/
COPY public/ ./public/
COPY next.config.ts tsconfig.json postcss.config.mjs components.json ./

RUN pnpm run build

# ── Stage 2: Production runner (Python agent + Node frontend) ──────────────────
FROM python:3.12-slim AS runner

# Release/image version, injected by CI (surfaced as OCI label + env)
ARG APP_VERSION=dev

# Node.js 20 (serves the built Next app) + tini (clean PID 1 signal handling)
RUN apt-get update && \
    apt-get install -y --no-install-recommends curl ca-certificates tini && \
    curl -fsSL https://deb.nodesource.com/setup_20.x | bash - && \
    apt-get install -y --no-install-recommends nodejs && \
    apt-get clean && rm -rf /var/lib/apt/lists/*

WORKDIR /app

# Python agent dependencies (own layer for build cache)
COPY agent/requirements.txt ./agent/requirements.txt
RUN pip install --no-cache-dir -r agent/requirements.txt

# Next.js production artifacts from stage 1
COPY --from=frontend /app/.next ./.next
COPY --from=frontend /app/node_modules ./node_modules
COPY --from=frontend /app/package.json ./
COPY --from=frontend /app/public ./public

# Agent source
COPY agent/ ./agent/

COPY entrypoint.sh ./
RUN chmod +x entrypoint.sh

ENV NODE_ENV=production \
    AGENT_URL=http://localhost:8000/ \
    APP_VERSION=${APP_VERSION}

EXPOSE 3000

LABEL org.opencontainers.image.title="AI Dashboard Canvas Agent (Docker)" \
      org.opencontainers.image.description="Dockerized generative-UI dashboard agent (Next.js + CopilotKit/AG-UI + Google ADK) from awesome-llm-apps" \
      org.opencontainers.image.source="https://github.com/marcelofmatos/ai-dashboard-canvas-agent" \
      org.opencontainers.image.vendor="marcelofmatos" \
      org.opencontainers.image.licenses="Apache-2.0"

ENTRYPOINT ["/usr/bin/tini", "--"]
CMD ["./entrypoint.sh"]
