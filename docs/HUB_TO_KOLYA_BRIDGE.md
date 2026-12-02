# Связка хаб / телефон → n8n → Коля

## Живая схема (проверено 2026-12-02, Europe/Dublin)

`Telegram @Languages_on_site_bot` **или** `POST /webhook/cloud-chat-router`  
→ n8n **`Multi-router — Telegram/Cloud → Cursor targets`** (`dzntHddcjqOWTnot`, active)  
→ нода **Create Agent** → `POST https://api.cursor.com/v1/agents`  
→ worker **`Languages-on-site`** + repo `https://github.com/yad267/Languages-on-site`  
→ poll → **TG: Send Result** / hub-inbox.

Старый одиночный воркфлоу `Languages on site — Telegram ↔ Cursor Bridge` **не активировать**: webhook `telegram-cursor-bridge-webhook` уже занят Multi-router.

## Рабочая паста Create Agent (live)

Файл: `n8n/CREATE_AGENT_NODE_PASTE.json` и `scripts/CREATE_AGENT_NODE_PASTE.live.json`

```json
{
  "prompt": {
    "text": "={{ JSON.stringify($json.promptText) }}",
    "images": "={{ JSON.stringify($json.images || []) }}"
  },
  "name": "={{ $json.agentName || \"TG Languages on site\" }}",
  "env": {
    "type": "machine",
    "name": "={{ $json.machineName || \"Languages-on-site\" }}"
  },
  "repos": [{
    "url": "={{ $json.repoUrl || \"https://github.com/yad267/Languages-on-site\" }}"
  }],
  "mode": "agent"
}
```

`machineName` / `repoUrl` для маршрута `languages-on-site` задаёт нода **Build Agent payload** (TABLE, hardcode — `$env` на VPS недоступен):

| routeId | machine | repo |
|---------|---------|------|
| `languages-on-site` (default) | `Languages-on-site` | `https://github.com/yad267/Languages-on-site.git` |
| `zavod-osnovnoy` | `zavod-osnovnoy` | `https://github.com/yad267/see.git` |
| `finuchet-kolya` | `finuchet-kolya` | `https://github.com/yad267/see.git` |

**Не** сажать LOS на `finuchet-kolya`: у него часто `repos: []` → «Unable To Complete Request».

## Экспорт живого воркфлоу

`scripts/multi-router-telegram-cloud-live.json` — снимок Multi-router после зелёного E2E (секреты/chatId/bot token заменены плейсхолдерами).

## Что было сломано → что сделано

| Симптом | Причина | Фикс |
|---------|---------|------|
| Create Agent / Parse падают | `$env` в jsonBody / Code на VPS **denied** | hardcode TABLE + `allowedChatId` в Parse; Create Agent через `$json.machineName` с дефолтом `Languages-on-site` |
| Красный чат N8n finuchet-kolya | worker без repo | не использовать для LOS; нужен **Languages-on-site** |
| Одиночный LOS WF 400 webhook | конфликт с Multi-router | live = Multi-router only |
| Хаб mid-flight на Колю | bind запрещён | только новый агент через n8n Create Agent |

## Проверка (факт 2026-12-02 ~21:28–21:32 UTC)

1. Cloud/хаб → `cloud-chat-router` → Create Agent `env.name=Languages-on-site`.
2. Агент отвечает: `MACHINE=MacBook-Air-2.local WORKER=Languages-on-site BRIDGE=OK`.
3. `TG: Send Result` → `ok: true` в Telegram.
4. Hub inbox: `status=FINISHED`, `routeId=languages-on-site`.

Пример agent id: `bc-dbfcf284-19d6-4ed3-8cf9-8bad939227e4`, `bc-6485a435-b923-40a1-be82-2b6b66b5cbd0`.

## Коля / worker

```bash
agent worker start --name Languages-on-site --worker-dir "$HOME/Developer/Languages-on-site"
```

Красный **N8n finuchet-kolya** не «лечить» для LOS — ждать новый агент на **Languages-on-site**.

## Повторный STATUS с телефона

`@Languages_on_site_bot` → `STATUS` (без префикса = route `languages-on-site`).  
Ожидание: ack «Агент запущен» → ответ с машины Languages-on-site.
