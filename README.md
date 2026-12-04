# Book Catalog — приложение для управления библиотекой

Учебный проект: настольное Windows-приложение с кнопками для каталога книг, читателей и выдач, подключённое к ASP.NET Core API и PostgreSQL.

## Возможности

- Просматривать каталог книг и добавлять книги.
- Просматривать читателей и регистрировать новых.
- Выдавать книгу выбранному читателю.
- Просматривать выдачи и возвращать книги.
- Проверять состояние API и обновлять списки.

## Компоненты

| Компонент | Назначение | Адрес |
|---|---|---|
| BookShelf desktop | Windows GUI на WPF/PowerShell | отдельное окно |
| Catalog Service | API каталога книг | `http://localhost:18081` |
| Member Service | API читателей | `http://localhost:18082` |
| Loan Service | API выдач и возвратов | `http://localhost:18083` |
| PostgreSQL | постоянное хранение | Docker network |

## Запуск на Windows

Требуются Docker Desktop с Compose и Windows с поддержкой WPF.

1. Открой папку проекта в PowerShell.
2. Запусти API и базу данных:

```powershell
docker compose up --pull always --build -d
docker compose ps
```

3. Запусти настольное приложение:

```powershell
.\desktop-app\BookShelf.exe
```

Откроется отдельное окно с вкладками «Книги», «Читатели» и «Выдачи». На вкладке выдач выбери активную строку и нажми «Вернуть выбранную». При закрытии незавершённые поля форм и выбранная вкладка сохраняются в `%LOCALAPPDATA%\BookShelf\app-state.json`; книги, читатели и выдачи сохраняются в PostgreSQL volume `book_catalog_db_data`.

Книги, читатели и выдачи хранятся в PostgreSQL volume `book_catalog_db_data`, поэтому переживают закрытие приложения и `docker compose down`. Незавершённые поля формы и выбранная вкладка восстанавливаются при следующем запуске. Не запускай `docker compose down -v`, если базу нужно сохранить.

## Проверки и API

Запустить smoke-тесты:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\scripts\smoke-test.ps1
```

Smoke-тест проверяет health API, создание книги и читателя, выдачу с межсервисной проверкой и возврат.

Swagger UI:

- Catalog: `http://localhost:18081/swagger`
- Members: `http://localhost:18082/swagger`
- Loans: `http://localhost:18083/swagger`

Остановить API и базу, сохранив данные:

```powershell
docker compose down
```

## Структура

```text
desktop-app/BookShelf.exe   # собранное Windows-приложение
desktop-app/BookShelf.ps1   # исходник WPF-интерфейса
desktop-app/build.ps1       # пересборка BookShelf.exe
desktop-app/BookShelfLauncher.cs # запускатель EXE
services/                   # три ASP.NET Core API
scripts/                    # PowerShell и shell smoke-тесты
postman/                    # коллекция API
docs/                       # C4-схемы и evidence
docker-compose.yml          # API и PostgreSQL
```
