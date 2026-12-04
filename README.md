# Book Catalog — микросервисная система

Учебный проект каталога книг с тремя независимыми ASP.NET Core Minimal API сервисами и PostgreSQL 16. Каждый сервис имеет собственную папку, API и Dockerfile. Сервисы используют отдельные таблицы одной БД; сервис выдачи книг вызывает каталог и читателей по HTTP перед созданием выдачи.

## Состав системы

| Сервис | Ответственность | Порт хоста | Основные маршруты |
|---|---|---:|---|
| `catalog-service` | CRUD/чтение каталога книг | 8081 | `GET /books`, `GET /books/{id}`, `POST /books`, `PUT /books/{id}`, `DELETE /books/{id}` |
| `member-service` | Регистрация и поиск читателей | 8082 | `GET /members`, `GET /members/{id}`, `POST /members` |
| `loan-service` | Создание и просмотр выдач | 8083 | `POST /loans`, `GET /loans` |
| `postgres` | Хранение данных | внутренний 5432 | PostgreSQL 16 |

## Минимальный пользовательский сценарий

1. Получить список книг: `GET http://localhost:8081/books`.
2. Получить читателя: `GET http://localhost:8082/members`.
3. Создать выдачу: `POST http://localhost:8083/loans` с `bookId` и `memberId`.
4. `loan-service` проверяет книгу через `catalog-service`, читателя через `member-service`, затем сохраняет выдачу в PostgreSQL.
5. Проверить выдачу: `GET http://localhost:8083/loans`.

## Запуск

Требуется Docker Desktop (Windows/macOS) или Docker Engine + Compose plugin (Linux).

```bash
git clone <URL-ВАШЕГО-GITHUB-РЕПОЗИТОРИЯ>
cd <ПАПКА-ПРОЕКТА>
docker compose up --build -d
docker compose ps
```

Должны быть запущены четыре контейнера: `postgres`, `catalog-service`, `member-service`, `loan-service`. База использует именованный volume `db_data`. При первом запуске сервисы создают необходимые таблицы и по одному примеру книги/читателя.

Проверка доступности:

```bash
curl http://localhost:8081/health
curl http://localhost:8082/health
curl http://localhost:8083/health
```

## Примеры API (bash, macOS/Linux/Git Bash)

```bash
# Книги и читатели
curl -i http://localhost:8081/books
curl -i http://localhost:8082/members

# Добавить книгу
curl -i -X POST http://localhost:8081/books \
  -H 'Content-Type: application/json' \
  -d '{"title":"Хоббит","author":"Джон Толкин","genre":"Фэнтези","year":1937}'

# Добавить читателя (email должен быть уникальным)
curl -i -X POST http://localhost:8082/members \
  -H 'Content-Type: application/json' \
  -d '{"name":"Анна Иванова","email":"anna@example.com"}'

# Создать выдачу: подставьте реальные ID из ответов выше
curl -i -X POST http://localhost:8083/loans \
  -H 'Content-Type: application/json' \
  -d '{"bookId":1,"memberId":1}'

# Посмотреть сохранённые выдачи
curl -i http://localhost:8083/loans
```

Для Windows PowerShell используйте `curl.exe` и экранирование JSON в соответствии с синтаксисом PowerShell.

## Проверка сохранения данных

Создайте выдачу, затем выполните:

```bash
docker compose down
docker compose up -d
curl http://localhost:8083/loans
```

Запись должна остаться, поскольку данные PostgreSQL хранятся в `db_data`. **Не используйте `docker compose down -v`**, если нужно сохранить данные: ключ `-v` удалит volume.

## Диагностика

```bash
docker compose ps
docker compose logs --tail=100 catalog-service
docker compose logs --tail=100 member-service
docker compose logs --tail=100 loan-service
docker compose logs --tail=100 postgres
```

## Архитектура C4

Редактируемая схема: `docs/architecture.drawio` (три страницы: Context, Container, Component). Экспорт основного контейнерного представления: `docs/architecture.png`. Коллекция запросов Postman: `postman/Book-Catalog.postman_collection.json`.

## Структура репозитория

```text
services/
  catalog-service/  # API + Dockerfile
  member-service/   # API + Dockerfile
  loan-service/     # API + Dockerfile
scripts/smoke-test.sh
postman/Book-Catalog.postman_collection.json
docs/architecture.drawio
docs/architecture.png
docker-compose.yml
README.md
```

## Материалы для защиты

Сохраните фактический вывод команд в `docs/evidence/` после запуска у себя:

```bash
mkdir -p docs/evidence
docker compose ps > docs/evidence/docker-compose-ps.txt
curl -s http://localhost:8081/books > docs/evidence/books.json
curl -s http://localhost:8082/members > docs/evidence/members.json
curl -s http://localhost:8083/loans > docs/evidence/loans.json
```

В текущем архиве эти доказательства намеренно не подменяются фиктивными логами: их нужно получить на машине, где работает Docker.
