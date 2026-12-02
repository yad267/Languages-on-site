# Связка хаб / телефон → n8n → Коля

## Старая схема (эталон)
`Telegram @Languages_on_site_bot` → n8n `Languages on site — Telegram ↔ Cursor Bridge` → `POST https://api.cursor.com/v1/agents` → **новый** агент на My Machines worker **`Languages-on-site`** (`~/Developer/Languages-on-site`).

Хаб (**Language on Site**) = память. Руки = TG + n8n + Mac.

## Что было сломано (2026-12-02)

| Симптом | Причина |
|---------|---------|
| Чат **N8n finuchet-kolya** красный «Unable To Complete Request» | Worker `finuchet-kolya` online, но **`repos: []`**. Агент без привязанного репо / мёртвая сессия. Для LOS это **неправильный** worker. |
| Бот TG не поднимает агента на Коле | В ноде Create Agent JSON Body было `$env['CURSOR_MACHINE_NAME']` / `$env['CURSOR_REPO_URL']`. На `n8n.yad26ai.uk` **`$env` в jsonBody недоступен** → Create Agent ломается. |
| Хаб сам не садится на Колю | mid-flight bind запрещён; нет `EOS_CURSOR_API_KEY`; `cloud-chat-router` → `accepted:false`; CF 403 на n8n API / hub-inbox с cloud IP. |

## Что починено в репо
1. `n8n/telegram-cursor-bridge.json` — Create Agent **хардкод**:
   - `env.name` = `Languages-on-site`
   - `repos[0].url` = `https://github.com/yad267/Languages-on-site`
   - systemContext path → `~/Developer/Languages-on-site`
2. Паста для живой ноды: `n8n/CREATE_AGENT_NODE_PASTE.json`
3. Скрипт хаба (после ключа): `scripts/hub-launch-kolya.sh`

## Что сделать на Коле / n8n (без этого зелёный агент не появится)
1. **n8n** (VPS): в воркфлоу LOS → нода Create Agent → JSON Body из `CREATE_AGENT_NODE_PASTE.json` (или re-import FIXED bridge). Credential **Cursor API Key (Basic)** должен быть валиден.
2. **Коля** — держать worker с репо:
   ```bash
   agent worker start --name Languages-on-site --worker-dir "$HOME/Developer/Languages-on-site"
   ```
3. Красный чат **N8n finuchet-kolya** не «оживлять» — открыть **новый** чат / дождаться нового агента от бота на **Languages-on-site**.
4. Если нужен именно worker `finuchet-kolya` (завод): стартовать с `--worker-dir` реального репо, иначе снова `repos: []` и Unable To Complete Request.

## Проверка
1. С телефона → `@Languages_on_site_bot` текст «STATUS» или задача España.
2. В Telegram: ack «Агент запущен».
3. На cursor.com/agents — новый агент на machine Languages-on-site (не красный finuchet).
4. Worker Languages-on-site → `isInUse=true` на время работы.
