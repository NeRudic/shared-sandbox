# Shared Dev Environment

Одно окружение для всех проектов — не нужно поднимать отдельный контейнер на каждый.

**Модель угроз:** галлюцинирующий LLM-агент. Разработчик даёт задачу и не проверяет каждый шаг — контейнер ограничивает радиус поражения.

## Отличие от per-project окружения

| | Per-project | Shared |
|---|---|---|
| Контейнеров | 1 на проект | 1 на всё |
| Где исходники | `./src/` внутри проекта | `./projects/` на хосте |
| Переключение проекта | Перезапуск контейнера | `cd projects/other` |
| Когда использовать | CI, полная изоляция | Повседневная разработка |

## Быстрый старт

### 1. Клонировать и настроить

```bash
git clone <repo-url> shared-dev
cd shared-dev
cp .env.example .env
# Отредактировать .env — вставить API-ключ
```

### 2. Собрать и запустить

```bash
docker compose build
docker compose up -d
```

### 3. Создать проект

```bash
mkdir -p projects/my-app/src projects/my-app/artifacts
```

### 4. Зайти и работать

```bash
docker compose exec shared-dev bash
cd my-app
claude
```

## Структура проекта

```
projects/<name>/
├── src/           исходники
├── artifacts/     билды, логи, сгенерированный код
├── node_modules/  npm-зависимости (авто)
├── .venv/         Python venv (авто)
└── README.md
```

## Модель безопасности

Контейнер спроектирован для защиты от **галлюцинаций LLM-агента**: разработчик даёт задачу,
не проверяет каждый шаг, а контейнер ограничивает радиус поражения.

- **Агент работает под uid 1000 (dev)** — не может перемонтировать ФС, менять системные файлы
- **Read-only rootfs** — `/` смонтирована только на чтение. Даже если агент найдёт дыру
  в изоляции, изменить системные бинарники или конфигурацию невозможно
- **Все capabilities сброшены** (`cap_drop: [ALL]`, `cap_add: []`) — нет ни одного
  привилегированного системного вызова
- **no-new-privileges** — setuid-бинари не могут повысить привилегии
- **IPC и PID namespace изолированы** — агент не видит процессы хоста
- **Docker-сокет не монтируется** — агент не может управлять Docker-демоном
- **Проекты в `./projects` монтируются** — агент может читать и редактировать код
- **Writable-директории** — каждая поддиректория проекта (`node_modules/`, `.venv/`,
  `artifacts/`) доступна на запись внутри bind-mount. Глобальные кэши
  (`~/.npm`, `~/.cache`, `~/.local`) живут в Docker named volumes
- **Resource limits**: 4 GB RAM, 2 CPU, 200 процессов — защита от fork-бомб
  и исчерпания памяти

## Anti-detection trade-offs

Контейнер скрывает основные Docker-индикаторы, чтобы LLM-агент не мог обнаружить,
что он работает в изолированном окружении:

| Индикатор | Статус | Как решено |
|---|---|---|
| `/.dockerenv` | ✅ Скрыт | Удаляется в entrypoint.sh при старте |
| `/etc/hostname` | ✅ Чистый | `hostname: dev-node` в docker-compose.yml |
| `/proc/1/cgroup` | ✅ Чистый (cgroup v2) | На cgroup v2 показывает `0::/` — без Docker-путей |
| `/proc/1/mountinfo` | ⚠️ Виден | Содержит overlay/docker-пути. Скрытие требует `CAP_SYS_ADMIN`, что противоречит модели безопасности. **Осознанный компромисс:** mount-привилегии опаснее, чем знание агента о контейнере |

На хостах с cgroup v1 `/proc/1/cgroup` может содержать `/docker/<id>`. Это legacy-режим;
большинство современных систем (Linux ≥ 4.15, Docker ≥ 20.10) используют cgroup v2.

## Переменные окружения

### Secrets (`.env` — не коммитится)

| Переменная | Описание |
|---|---|
| `ANTHROPIC_AUTH_TOKEN` | API-ключ |

### Конфигурация (`docker-compose.yml`)

| Переменная | Значение |
|---|---|
| `ANTHROPIC_BASE_URL` | `https://api.deepseek.com/anthropic` |
| `ANTHROPIC_MODEL` | `deepseek-v4-pro[1m]` |
| `ANTHROPIC_DEFAULT_OPUS_MODEL` | `deepseek-v4-pro` |
| `ANTHROPIC_DEFAULT_SONNET_MODEL` | `deepseek-v4-pro` |
| `ANTHROPIC_DEFAULT_HAIKU_MODEL` | `deepseek-v4-flash` |
| `CLAUDE_CODE_SUBAGENT_MODEL` | `deepseek-v4-pro` |
| `CLAUDE_CODE_EFFORT_LEVEL` | `max` |
| `CLAUDE_CODE_ENABLE_GATEWAY_MODEL_DISCOVERY` | `1` |
| `CLAUDE_CODE_AUTO_COMPACT_WINDOW` | `190000` |

## Управление

```bash
docker compose ps          # статус
docker compose logs -f     # логи
docker compose stop        # остановка
docker compose down -v     # полная очистка (тома удалятся, projects/ — нет)
```

## FAQ

### Как добавить существующий проект?

```bash
# Windows (cmd, админ)
mklink /D projects\my-app D:\path\to\my-app

# Linux / WSL
ln -s /path/to/my-app projects/my-app
```

### Как обновить глобальные npm-пакеты?

```bash
docker compose exec shared-dev bash
npm update -g typescript ts-node nodemon @anthropic-ai/claude-code
```

При пересборке образа пакеты вернутся к версиям из Dockerfile.

### Как добавить системный пакет?

Отредактировать Dockerfile (секция `apt-get install`), пересобрать образ:

```bash
docker compose build --no-cache
docker compose up -d --force-recreate
```
