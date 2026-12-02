# Связка хаб (Language on Site) → Mac Kolya

## Цель
Хаб-чат (`bc-01a13043…`, cloud Linux) **не умеет** `xcodebuild`. Сборка/установка iOS — только на worker **Languages-on-site** (`~/Developer/Languages-on-site` на MacBook Air Kolya).

## Что уже живое
| Кусок | Статус |
|-------|--------|
| Worker `Languages-on-site` (My Machines) | Online (darwin) |
| Telegram bot `@Languages_on_site_bot` webhook | `…/webhook/telegram-cursor-bridge-webhook/webhook` |
| Эталон n8n | `n8n/telegram-cursor-bridge.json` → `POST https://api.cursor.com/v1/agents` с `env.type=machine`, `env.name=Languages-on-site` |

## Что сломано / дыры (2026-12-02)
1. **Хаб mid-flight → worker** — Cursor не даёт привязать уже running cloud-чат к My Machines. `Task` принимает только `same_machine` \| `new_cloud_vm` (без `workerId`).
2. **Нет `EOS_CURSOR_API_KEY`** в secrets хаба → нельзя самому вызвать Cloud Agents API.
3. **GitHub `@cursoragent worker=…`** срабатывает только от **твоего** GitHub (trusted), не от `cursor[bot]`.
4. **`cloud-chat-router`** отвечает `accepted:false` или CF 403 — хаб→n8n не поднимает агента.
5. Симуляция Telegram update с cloud IP → Cloudflare **1010**.

## Починка (порядок)
1. Добавить secret окружения хаба: **`EOS_CURSOR_API_KEY`** = User API Key из [Cursor Dashboard → API Keys](https://cursor.com/dashboard?tab=integrations) (Basic auth к `api.cursor.com`).
2. После появления ключа хаб запускает агента так:

```bash
curl -sS https://api.cursor.com/v1/agents \
  -u "$EOS_CURSOR_API_KEY:" \
  -H 'Content-Type: application/json' \
  -d '{
    "prompt": { "text": "<задача>" },
    "name": "LOS from hub",
    "env": { "type": "machine", "name": "Languages-on-site" },
    "repos": [{ "url": "https://github.com/yad267/Languages-on-site", "startingRef": "cursor/spain-phrases-track-0d96" }],
    "mode": "agent"
  }'
```

Скрипт: `scripts/hub-launch-kolya.sh`.

3. Держать worker:  
   `agent worker start --name Languages-on-site --worker-dir "$HOME/Developer/Languages-on-site"`
4. (Опционально) починить n8n `cloud-chat-router`, чтобы `accepted:true` для `routeId=languages-on-site` + `hubAgentId`.

## Как работало раньше (телефон)
`Telegram @Languages_on_site_bot` → n8n bridge → `POST api.cursor.com/v1/agents` (`env.type=machine`, `name=Languages-on-site`) → новый агент на Коле.

Этот путь **не через хаб-чат**. Хаб = память; руки = TG+n8n+Mac.

## España прямо сейчас
1. **Как раньше:** напиши боту `@Languages_on_site_bot` текст про checkout `cursor/spain-phrases-track-0d96` + build EnglishOnSite + iPhone.
2. Или PR-комментарий **своим** GitHub:
```
@cursoragent worker=Languages-on-site checkout cursor/spain-phrases-track-0d96; preserve Secrets.local; build EnglishOnSite; install Simulator+iPhone; smoke Уроки→España→Аэропорт; report MACHINE/BUILD/PHONE
```

## Восстановить хаб→Коля
1. Secret `EOS_CURSOR_API_KEY` в окружении хаба.
2. Починить `cloud-chat-router` (сейчас `accepted:false`) + CF на `hub-result-inbox` / n8n API с cloud IP.
