# Book Catalog API

Учебный REST API для каталога книг на .NET 9 (ASP.NET Core Minimal API), PostgreSQL и Docker Compose.

## Сущность Book

- `id` — идентификатор, создаётся базой;
- `title` — название книги (обязательно);
- `author` — автор (обязательно);
- `genre` — жанр;
- `year` — год издания.

При первом запуске создаётся таблица `books` и добавляются четыре демонстрационные книги, если таблица пуста.

## CRUD API

| Метод | URL | Назначение |
|---|---|---|
| GET | `/health` | Проверка API и БД |
| GET | `/books` | Список книг |
| GET | `/books/{id}` | Одна книга |
| POST | `/books` | Добавить книгу |
| PUT | `/books/{id}` | Изменить книгу |
| DELETE | `/books/{id}` | Удалить книгу |

## Структура проекта

```text
BookCatalog/
├── Program.cs
├── BookCatalog.Api.csproj
├── Dockerfile
├── docker-compose.yml
├── .dockerignore
├── .gitignore
├── README.md
└── docs/
```

## Запуск

Из папки проекта выполните:

```bash
docker compose up -d --build
docker compose ps
```

Убедитесь, что `book-db` имеет статус `healthy`, а `book-api` запущен.

## Проверка запросов

В PowerShell используйте `curl.exe`.

```bash
curl.exe http://localhost:8080/health
curl.exe http://localhost:8080/books
curl.exe http://localhost:8080/books/1

curl.exe -i -X POST http://localhost:8080/books -H "Content-Type: application/json" -d "{\"title\":\"Хоббит\",\"author\":\"Джон Толкин\",\"genre\":\"Фэнтези\",\"year\":1937}"

curl.exe -i -X PUT http://localhost:8080/books/5 -H "Content-Type: application/json" -d "{\"title\":\"Хоббит\",\"author\":\"Джон Р. Р. Толкин\",\"genre\":\"Фэнтези\",\"year\":1937}"

curl.exe -i -X DELETE http://localhost:8080/books/5
```

ID новой книги смотри в ответе POST; обычно это 5 при первом запуске.

## Проверка сохранения данных

Добавьте книгу запросом POST, затем выполните:

```bash
docker compose down
docker compose up -d
curl.exe http://localhost:8080/books
```

Книга должна остаться в списке: данные хранятся в именованном томе `book_data`.

Важно: `docker compose down -v` удаляет том и данные. Для обычной проверки используй `docker compose down` без `-v`.

## Логи и результаты

```bash
docker compose ps
docker compose logs api
docker compose logs db
```

Можно сохранить вывод команд в папку `docs`. Например:

```powershell
docker compose ps > docs/docker-ps.txt
curl.exe http://localhost:8080/books > docs/api-response.txt
docker compose logs api > docs/docker-logs.txt
```

## Остановка

```bash
docker compose down
```

## Как устроен Docker Compose

- `api` — наше .NET-приложение, собирается из Dockerfile;
- `db` — контейнер PostgreSQL 16;
- `CONNECTION_STRING` — строка подключения API к базе. `Host=db` — имя сервиса БД в сети Compose;
- `depends_on` с `service_healthy` — API ждёт готовности PostgreSQL;
- `book-net` — общая сеть двух сервисов;
- `book_data` — именованный том для постоянного хранения данных PostgreSQL.

## Вопросы для защиты

**Какая тема проекта?**  
Каталог книг. Основная сущность `Book` содержит название, автора, жанр и год издания.

**Какие CRUD-операции реализованы?**  
Create — POST, Read — GET, Update — PUT, Delete — DELETE.

**Какие сервисы описаны в Compose?**  
`api` — .NET API и `db` — PostgreSQL.

**Почему API подключается к `Host=db`, а не localhost?**  
Внутри Docker Compose сервисы обращаются друг к другу по имени сервиса в общей сети. `localhost` внутри API указывал бы на сам контейнер API.

**Зачем нужен volume `book_data`?**  
Он хранит файлы базы отдельно от контейнера, поэтому записи сохраняются после пересоздания контейнеров.

**Как проверили сохранение?**  
Добавили книгу, выполнили `docker compose down`, затем `docker compose up -d` и снова запросили GET `/books`.
