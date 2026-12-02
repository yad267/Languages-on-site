# Связка хаб / телефон → n8n → Коля

## Эталон (follow-up only, 2026-12-02)
`Telegram @Languages_on_site_bot` **или** `POST /webhook/cloud-chat-router`  
→ n8n **Multi-router** (`dzntHddcjqOWTnot`)  
→ `POST https://api.cursor.com/v1/agents/bc-2aca8b64-5fb6-4afa-8a6d-6562eb831c12/runs`  
→ **существующий** агент **N8n finuchet-kolya** (worker `finuchet-kolya` на Mac Kolya).

**Запрещено:** создавать новых агентов/чаты (`POST /v1/agents`).  
**Запрещены хосты:** `Air-2` / `MacBook-Air-2` / `sputnik-d` / `Sputnik_D` / user `Sputnik` / Linux cloud.

Хаб (**Language on Site**) = память. Руки = TG + n8n + follow-up на Колю.

## Фиксированный агент

| Поле | Значение |
|------|----------|
| Agent name | `N8n finuchet-kolya` |
| Agent id | `bc-2aca8b64-5fb6-4afa-8a6d-6562eb831c12` |
| API | `POST /v1/agents/{id}/runs` (follow-up) |
| Cursor worker | `finuchet-kolya` |
| Hostname gate | содержит `Kolya`; бан только Sputnik_D/Air-2 |
| Repo (LOS) | `https://github.com/yad267/Languages-on-site` |
| Guard | `scripts/require-kolya-host.sh` |
| Hub launch | `scripts/hub-launch-kolya.sh` (тоже follow-up only) |

## Файлы в репо
1. `n8n/CREATE_AGENT_NODE_PASTE.json` — URL `/runs` + prompt body (без create)
2. `n8n/telegram-cursor-bridge.json` — эталон follow-up
3. `scripts/hub-launch-kolya.sh` — `POST …/runs` на фиксированный id
4. `scripts/require-kolya-host.sh` — пропускает Kolya, блокирует Sputnik_D/Air-2

## На Коле
```bash
# Worker для N8n finuchet-kolya (должен быть online)
agent worker start --name finuchet-kolya --worker-dir "$HOME/Developer/Languages-on-site"
```
На Sputnik_D / Air-2 **не** поднимать этот worker.

## Проверка
1. Мост → ack «Follow-up → N8n finuchet-kolya» (тот же `bc-2aca8b64…`).
2. Новый агент **не** появляется в списке.
3. `hostname` / ComputerName → Kolya; `require-kolya-host.sh` → `KOLYA_HOST_OK`.
