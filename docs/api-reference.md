# Book Catalog — API Reference

Swagger UI является актуальной интерактивной документацией.

- Catalog: http://localhost:8081/swagger
- Members: http://localhost:8082/swagger
- Loans: http://localhost:8083/swagger

## Catalog Service (8081)

| Method | Path | Purpose |
|---|---|---|
| GET | `/health` | Health check |
| GET | `/books` | List books |
| GET | `/books/{id}` | Get a book |
| POST | `/books` | Create a book |
| PUT | `/books/{id}` | Update a book |
| DELETE | `/books/{id}` | Delete a book |

Example request body:

```json
{ "title": "The Hobbit", "author": "J. R. R. Tolkien", "genre": "Fantasy", "year": 1937 }
```

## Member Service (8082)

| Method | Path | Purpose |
|---|---|---|
| GET | `/health` | Health check |
| GET | `/members` | List members |
| GET | `/members/{id}` | Get a member |
| POST | `/members` | Register a member |

Example request body:

```json
{ "name": "Anna Ivanova", "email": "anna@example.test" }
```

## Loan Service (8083)

| Method | Path | Purpose |
|---|---|---|
| GET | `/health` | Health check |
| GET | `/loans` | List loans |
| POST | `/loans` | Create a loan (validates book and member via HTTP) |
| POST | `/loans/{id}/return` | Return a book |

Example request body:

```json
{ "bookId": 1, "memberId": 1 }
```

## Typical demonstration flow

1. `GET /books` — copy a real book ID.
2. `POST /members` — create a member and copy the returned ID.
3. `POST /loans` — send both IDs; Loan Service checks Catalog and Member services before writing to PostgreSQL.
4. `GET /loans` — verify the new loan.
5. `POST /loans/{id}/return` — return the book.
