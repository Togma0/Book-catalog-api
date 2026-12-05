# Book Catalog — приложение для управления библиотекой

Учебный проект: настольное Windows-приложение с кнопками для каталога книг, читателей и выдач, подключённое к ASP.NET Core API и PostgreSQL.

## Возможности

- Просматривать каталог книг и добавлять книги.
- Просматривать читателей и регистрировать новых.
- Выдавать книгу выбранному читателю.
- Просматривать выдачи и возвращать книги.
- Проверять состояние API и обновлять списки.
- Видеть в каталоге статус книги; выданные книги исключаются из списка доступных для новой выдачи и снова появляются после возврата.
- Сохранять незавершённые поля и выбранную вкладку при закрытии настольного приложения.

## Что реализовано и проверено

- Разделены три API-сервиса: каталог книг, читатели и выдачи; у каждого собственные папка, API и Dockerfile.
- Loan Service проверяет книгу и читателя вызовами Catalog Service и Member Service перед созданием выдачи.
- PostgreSQL запускается через Docker Compose и хранит данные в именованном volume `book_catalog_db_data`.
- Добавлено настольное Windows-приложение `BookShelf.exe` с формами книг и читателей, таблицей выдач, возвратом, статусами, темой северного сияния и переключаемым снегом.
- При действиях интерфейса проигрывается сгенерированный звук «взмаха палочки».
- Smoke-тест проверяет health endpoints, создание книги и читателя, межсервисную выдачу и возврат. Последний запуск завершился сообщением `Smoke test passed.`
- Проверены Compose-конфигурация, сборка сервисов и доступность API; все три API и PostgreSQL показали состояние `healthy`.

## Архитектура C4

Редактируемая схема `docs/architecture.drawio` содержит все три уровня C4:

- **Context:** библиотекарь, администратор, система BookShelf и реестры базовых образов.
- **Container:** настольный клиент, три API-сервиса, PostgreSQL, Docker Compose и связи между ними.
- **Component:** API, HTTP-проверки выдач, Npgsql и таблицы базы данных.

Проверка состава схемы: `powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\\scripts\\validate-context-diagram.ps1`.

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
