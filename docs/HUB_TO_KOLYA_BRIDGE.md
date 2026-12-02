# Связка хаб / телефон → n8n → Коля

## Эталон (жёсткий роутинг)
`Telegram @Languages_on_site_bot` → n8n bridge → `POST https://api.cursor.com/v1/agents` → агент **только** на My Machines **`MacBook Air- Kolya`** (`~/Developer/Languages-on-site`).

**Запрещено:** `MacBook-Air-2` / user `Sputnik` / cloud Linux. Имя воркера `Languages-on-site` **нельзя** использовать в `env.name` — Cursor часто сажает его на Air-2.

Хаб (**Language on Site**) = память. Руки = TG + n8n + Mac Kolya.

## Выбор машины (хардкод)

| Поле | Значение |
|------|----------|
| Cursor `env.name` | `MacBook Air- Kolya` |
| Hostname gate | `MacBook-Air-Kolya` / `*.local` / contains `kolya` |
| Forbidden | `MacBook-Air-2`, user `Sputnik` |
| Repo | `https://github.com/yad267/Languages-on-site` |
| Guard script | `scripts/require-kolya-host.sh` (exit 42 если не Коля) |
| Hub launch | `scripts/hub-launch-kolya.sh` |

## Что было сломано (2026-12-02)

| Симптом | Причина |
|---------|---------|
| Сборки PR 36 / España на Air-2 | `env.name=Languages-on-site` резолвился в Air-2 (тот же label на двух Mac) |
| Чат **N8n finuchet-kolya** красный | Worker `finuchet-kolya` с `repos: []` |
| `$env` в Create Agent jsonBody | На VPS n8n `$env` недоступен — только хардкод |

## Файлы в репо
1. `n8n/CREATE_AGENT_NODE_PASTE.json` — `MacBook Air- Kolya`
2. `scripts/hub-launch-kolya.sh` — тот же machine + gate в промпте
3. `scripts/require-kolya-host.sh` — hostname gate перед xcodebuild
4. Живой n8n: нода **Build Agent payload** → `machine: 'MacBook Air- Kolya'`

## На Коле
```bash
# Уникальное имя воркера = имя машины в Cursor API
agent worker start --name "MacBook Air- Kolya" --worker-dir "$HOME/Developer/Languages-on-site"
```
На Air-2 **не** поднимать worker с именем `Languages-on-site` / `MacBook Air- Kolya`.

## Проверка
1. Бот / мост → ack.
2. cursor.com/agents → machine **MacBook Air- Kolya** (не Air-2).
3. Агент: `hostname` → `MacBook-Air-Kolya*`.
4. `scripts/require-kolya-host.sh` → `KOLYA_HOST_OK`.
