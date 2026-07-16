# ai-dashboard-canvas-agent (Docker)

Empacotamento em container do **AI Dashboard Canvas Agent** — um agente de **UI generativa**
que monta e edita um painel interativo por conversa: fixa métricas e desenha gráficos
(linha/barra/pizza) num canvas, buscando dados na web via um sub-agente de busca do Google.
Front **Next.js** com **CopilotKit** + **AG-UI** e agente **Google ADK/FastAPI** (Gemini).

- **Upstream:** [Shubhamsaboo/awesome-llm-apps](https://github.com/Shubhamsaboo/awesome-llm-apps) — `generative_ui_agents/ai-dashboard-canvas-agent`
- **Imagem:** `ghcr.io/marcelofmatos/ai-dashboard-canvas-agent`
- **Stack Portainer:** [`marcelofmatos/portainer-stacks`](https://github.com/marcelofmatos/portainer-stacks) → `dashboard-canvas/`

## Arquitetura da imagem

Imagem **combinada** (um único container roda os dois processos):

| Processo | Porta | Papel |
|---|---|---|
| Next.js (`next start`) | `3000` | UI web (exposta) — proxia o chat para o agente via `AGENT_URL` |
| Agente (`uvicorn server:app`) | `8000` | Google ADK/FastAPI (Gemini); detém a chave de API |

O `entrypoint.sh` sobe o agente em background e serve o front em foreground; se qualquer
um dos dois cair, o container encerra (o orquestrador reinicia).

## Variáveis de ambiente

| Variável | Obrigatória | Default | Descrição |
|---|:---:|---|---|
| `GOOGLE_API_KEY` | ✅ | — | Chave Google/Gemini (agente ADK) |
| `AGENT_URL` | ❌ | `http://localhost:8000/` | URL front→agente |

## Uso rápido (Docker)

```bash
docker run --rm -p 3000:3000 \
  -e GOOGLE_API_KEY=AIza... \
  ghcr.io/marcelofmatos/ai-dashboard-canvas-agent:latest
# abra http://localhost:3000
```

## Build e release

Imagem publicada pelo workflow **🚀 Release and build** (`workflow_dispatch`): calcula a
próxima versão SemVer, cria tag + release e publica em `ghcr.io/marcelofmatos/ai-dashboard-canvas-agent`
com as tags `x.y.z`, `x.y`, `x` e `latest`. Build local:

```bash
docker build -t ghcr.io/marcelofmatos/ai-dashboard-canvas-agent:dev .
```

## Licença

Código sob **MIT** (licença própria do app; a coleção awesome-llm-apps é Apache-2.0). Ver [LICENSE](LICENSE).
