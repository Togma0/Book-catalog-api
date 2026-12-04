# Book Catalog — микросервисная система управления библиотекой

Учебный проект для демонстрации микросервисной архитектуры на ASP.NET Core, Docker Compose и PostgreSQL 16. Система разделена на три независимых API-сервиса. Сценарий выдачи книги демонстрирует реальное взаимодействие сервисов по HTTP.

## 1. Идея и пользовательский сценарий

Система помогает вести каталог книг, регистрировать читателей и фиксировать выдачу/возврат книг.

**Демонстрационный сценарий:**
1. Получить список книг из Catalog Service.
2. Зарегистрировать читателя через Member Service.
3. Создать выдачу через Loan Service.
4. При создании выдачи Loan Service самостоятельно обращается к Catalog Service и Member Service и проверяет, что книга и читатель существуют.
5. Получить список выдач и вернуть книгу.
6. Перезапустить контейнеры и убедиться, что данные сохранились в PostgreSQL volume `db_data`.

## 2. Архитектура и ответственность

| Компонент | Ответственность | Порт хоста | База/таблица |
|---|---|---:|---|
| Catalog Service | CRUD каталога книг | 8081 | `books` |
| Member Service | регистрация и чтение читателей | 8082 | `members` |
| Loan Service | выдача, просмотр и возврат книг; HTTP-проверка зависимостей | 8083 | `loans` |
| PostgreSQL 16 | постоянное хранение данных | внутренний 5432 | `book_catalog` |

Каждый сервис имеет отдельную папку, `.csproj` и Dockerfile. Сервисы используют отдельные таблицы общей учебной базы PostgreSQL. Межсервисные вызовы выполняются по внутренним DNS-именам Docker Compose: `catalog-service:8080` и `member-service:8080`.

### C4

Редактируемая схема находится в `docs/architecture.drawio` и содержит три страницы:
- Context — система и внешние участники;
- Container — API-сервисы, PostgreSQL и связи;
- Component — внутренние компоненты/ответственности сервисов.

Экспорт схемы: `docs/architecture.png`.

## 3. Технологии

- .NET 9 / ASP.NET Core Minimal API
- PostgreSQL `postgres:16`
- Npgsql
- Dockerfile (multi-stage build) для каждого сервиса
- Docker Compose
- Postman Collection 2.1 и curl
- C4 diagrams.net / draw.io

## 4. Запуск с нуля

Требуется Docker Desktop (Windows/macOS) или Docker Engine + Docker Compose plugin (Linux).

Склонируйте репозиторий и перейдите в его папку:

```bash
git clone <URL-ВАШЕГО-GITHUB-РЕПОЗИТОРИЯ>
cd book-catalog-github-ready
```

Создайте локальный `.env` из шаблона (не коммитьте `.env` с реальным паролем):

```bash
cp .env.example .env
```

В Windows PowerShell можно просто выполнить `Copy-Item .env.example .env`.

Запустите всю систему:

```bash
docker compose up --build -d
docker compose ps
```

Первичная сборка может занять несколько минут, поскольку Docker загружает SDK/runtime .NET и PostgreSQL. Проверить логи:

```bash
docker compose logs -f
```

Остановить контейнеры, сохранив данные:

```bash
docker compose down
```

**Не используйте `docker compose down -v`, если хотите сохранить данные:** параметр `-v` удаляет volume базы.

## 5. Проверка API

### Health endpoints

Откройте в браузере или вызовите curl:

```bash
curl -i http://localhost:8081/health
curl -i http://localhost:8082/health
curl -i http://localhost:8083/health
```

Ожидается HTTP 200 и JSON со статусом `healthy`.

### Получить начальные данные

```bash
curl http://localhost:8081/books
curl http://localhost:8082/members
```

При первом старте создаются демонстрационная книга и читатель. Их ID нужно брать из фактических ответов API, а не предполагать заранее.

### Создать книгу

```bash
curl -i -X POST http://localhost:8081/books \
  -H "Content-Type: application/json" \
  -d '{"title":"Хоббит","author":"Джон Р. Р. Толкин","genre":"Фэнтези","year":1937}'
```

### Создать читателя

```bash
curl -i -X POST http://localhost:8082/members \
  -H "Content-Type: application/json" \
  -d '{"name":"Анна Иванова","email":"anna.ivanova@example.com"}'
```

Email должен быть уникальным.

### Создать выдачу — межсервисное взаимодействие

Подставьте `bookId` и `memberId`, полученные из ответов выше:

```bash
curl -i -X POST http://localhost:8083/loans \
  -H "Content-Type: application/json" \
  -d '{"bookId":1,"memberId":1}'
```

Успешный ответ содержит `validatedBy: ["catalog-service","member-service"]`. Это подтверждает, что Loan Service проверил книгу и читателя через два других API до сохранения выдачи.

Проверить выдачи и вернуть книгу:

```bash
curl http://localhost:8083/loans
curl -i -X POST http://localhost:8083/loans/1/return
```

Для возврата используйте фактический ID выдачи из ответа `POST /loans`.

### Postman

Импортируйте `postman/Book-Catalog.postman_collection.json`. Коллекция содержит запросы health-check, создание книги, создание читателя, создание выдачи, просмотр выдач и возврат. Переменные ID сохраняются тестами Postman автоматически.

## 6. Проверка сохранения PostgreSQL volume

1. Создайте книгу или выдачу.
2. Запомните ID и проверьте запись через GET.
3. Выполните:

```bash
docker compose down
docker compose up -d
```

4. Повторите GET-запрос. Запись должна остаться, так как PostgreSQL хранит файлы в именованном volume `db_data` (фактическое имя Compose volume: `book_catalog_db_data`).

Посмотреть volume:

```bash
docker volume ls
```

## 7. Автоматическая проверка

Для Linux/macOS/Git Bash:

```bash
sh scripts/smoke-test.sh
```

Для Windows PowerShell:

```powershell
.\scripts\smoke-test.ps1
```

Скрипты проверяют доступность сервисов, создают уникальную книгу и читателя, создают выдачу через Loan Service и выводят список выдач.

## 8. Диагностика

```bash
docker compose ps
docker compose logs --tail=100 catalog-service
docker compose logs --tail=100 member-service
docker compose logs --tail=100 loan-service
docker compose logs --tail=100 postgres
```

Порты `8081`, `8082`, `8083` должны быть свободны на компьютере. Если порт занят, измените левую часть соответствующего отображения `HOST:CONTAINER` в `docker-compose.yml`.

## 9. Структура репозитория

```text
services/
  catalog-service/   # каталог книг, API, Dockerfile
  member-service/    # читатели, API, Dockerfile
  loan-service/      # выдачи/возвраты, HTTP-интеграция, Dockerfile
postman/
  Book-Catalog.postman_collection.json
scripts/
  smoke-test.sh
  smoke-test.ps1
docs/
  architecture.drawio
  architecture.png
  architecture.dot
  evidence/
docker-compose.yml
.env.example
README.md
```

## 10. Что показать на защите

1. `docker compose up --build -d` — сборка и запуск всей системы.
2. `docker compose ps` — три сервиса и PostgreSQL в состоянии `Up`; PostgreSQL должен быть `healthy`.
3. Три health endpoints — HTTP 200.
4. Создание книги и читателя через разные сервисы.
5. `POST /loans` — успешная выдача и поле `validatedBy`, показывающее вызовы Catalog и Member.
6. `GET /loans` и `POST /loans/{id}/return`.
7. `docker compose down`, затем `docker compose up -d` и повторный GET — доказательство сохранения данных.
8. Открыть C4 схему в draw.io и README.

### Материалы подтверждения

Сохраняйте только фактический вывод своей машины в `docs/evidence/`. Шаблон и команды находятся в `docs/evidence/README.md`. Скриншоты должны показывать реальные результаты запуска и запросов.

## 11. Ограничения учебной версии

- Для простоты сервисы используют отдельные таблицы в одной базе PostgreSQL; в промышленной системе обычно рассматривают отдельные базы/схемы и владение данными каждым сервисом.
- Межсервисные вызовы синхронные HTTP-запросы.
- Аутентификация, авторизация, миграции БД и распределённые транзакции не входят в минимальный учебный объём.
- Выдача проверяет существование книги и читателя, но не реализует складской учёт экземпляров/лимиты выдачи.
