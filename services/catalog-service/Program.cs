using Npgsql;

var builder = WebApplication.CreateBuilder(args);

// OpenAPI + Swagger UI: interactive API documentation for local development/demo.
builder.Services.AddEndpointsApiExplorer();
builder.Services.AddSwaggerGen(options =>
{
    options.SwaggerDoc("v1", new Microsoft.OpenApi.Models.OpenApiInfo
    {
        Title = "Catalog Service API",
        Version = "v1",
        Description = "Book Catalog microservice API. Try endpoints directly from Swagger UI."
    });
});
var connectionString = builder.Configuration["CONNECTION_STRING"]
    ?? throw new InvalidOperationException("CONNECTION_STRING is required.");

var app = builder.Build();

// Keep Swagger available in the container so the API can be demonstrated in class.
app.UseSwagger();
app.UseSwaggerUI(options =>
{
    options.SwaggerEndpoint("/swagger/v1/swagger.json", "Catalog Service API v1");
    options.RoutePrefix = "swagger";
});

await InitializeDatabaseAsync(connectionString);

app.MapGet("/", () => Results.Ok(new
{
    service = "catalog-service",
    description = "Book catalog API",
    endpoints = new[] { "GET /health", "GET /books", "GET /books/{id}", "POST /books", "PUT /books/{id}", "DELETE /books/{id}" }
}));

app.MapGet("/health", () => Results.Ok(new { service = "catalog-service", status = "healthy" }))
    .WithTags("System")
    .WithSummary("Health check");

app.MapGet("/books", async (CancellationToken ct) =>
{
    await using var db = new NpgsqlConnection(connectionString);
    await db.OpenAsync(ct);
    await using var cmd = new NpgsqlCommand(
        "SELECT id, title, author, genre, year FROM books ORDER BY id", db);
    await using var reader = await cmd.ExecuteReaderAsync(ct);
    var books = new List<BookResponse>();
    while (await reader.ReadAsync(ct))
        books.Add(ReadBook(reader));
    return Results.Ok(books);
});

app.MapGet("/books/{id:int}", async (int id, CancellationToken ct) =>
{
    await using var db = new NpgsqlConnection(connectionString);
    await db.OpenAsync(ct);
    await using var cmd = new NpgsqlCommand(
        "SELECT id, title, author, genre, year FROM books WHERE id = @id", db);
    cmd.Parameters.AddWithValue("id", id);
    await using var reader = await cmd.ExecuteReaderAsync(ct);
    return await reader.ReadAsync(ct)
        ? (IResult)Results.Ok(ReadBook(reader))
        : Results.NotFound(new { error = "Book not found", bookId = id });
});

app.MapPost("/books", async (BookInput input, CancellationToken ct) =>
{
    var error = Validate(input);
    if (error is not null) return Results.ValidationProblem(new Dictionary<string, string[]> { ["book"] = [error] });

    await using var db = new NpgsqlConnection(connectionString);
    await db.OpenAsync(ct);
    await using var cmd = new NpgsqlCommand("""
        INSERT INTO books(title, author, genre, year)
        VALUES (@title, @author, @genre, @year)
        RETURNING id, title, author, genre, year
        """, db);
    AddBookParameters(cmd, input);
    await using var reader = await cmd.ExecuteReaderAsync(ct);
    await reader.ReadAsync(ct);
    var book = ReadBook(reader);
    return Results.Created($"/books/{book.Id}", book);
});

app.MapPut("/books/{id:int}", async (int id, BookInput input, CancellationToken ct) =>
{
    var error = Validate(input);
    if (error is not null) return Results.ValidationProblem(new Dictionary<string, string[]> { ["book"] = [error] });

    await using var db = new NpgsqlConnection(connectionString);
    await db.OpenAsync(ct);
    await using var cmd = new NpgsqlCommand("""
        UPDATE books SET title=@title, author=@author, genre=@genre, year=@year
        WHERE id=@id
        RETURNING id, title, author, genre, year
        """, db);
    AddBookParameters(cmd, input);
    cmd.Parameters.AddWithValue("id", id);
    await using var reader = await cmd.ExecuteReaderAsync(ct);
    return await reader.ReadAsync(ct)
        ? (IResult)Results.Ok(ReadBook(reader))
        : Results.NotFound(new { error = "Book not found", bookId = id });
});

app.MapDelete("/books/{id:int}", async (int id, CancellationToken ct) =>
{
    await using var db = new NpgsqlConnection(connectionString);
    await db.OpenAsync(ct);
    await using var cmd = new NpgsqlCommand("DELETE FROM books WHERE id=@id", db);
    cmd.Parameters.AddWithValue("id", id);
    return await cmd.ExecuteNonQueryAsync(ct) > 0
        ? Results.NoContent()
        : Results.NotFound(new { error = "Book not found", bookId = id });
});

app.Run();

static string? Validate(BookInput input)
{
    if (string.IsNullOrWhiteSpace(input.Title)) return "Title is required.";
    if (input.Title.Length > 150) return "Title must be 150 characters or fewer.";
    if (string.IsNullOrWhiteSpace(input.Author)) return "Author is required.";
    if (input.Author.Length > 100) return "Author must be 100 characters or fewer.";
    if (input.Year is < 0 or > 2100) return "Year must be between 0 and 2100.";
    return null;
}

static void AddBookParameters(NpgsqlCommand cmd, BookInput input)
{
    cmd.Parameters.AddWithValue("title", input.Title!.Trim());
    cmd.Parameters.AddWithValue("author", input.Author!.Trim());
    cmd.Parameters.AddWithValue("genre", string.IsNullOrWhiteSpace(input.Genre) ? "Не указан" : input.Genre.Trim());
    cmd.Parameters.AddWithValue("year", input.Year ?? DateTime.UtcNow.Year);
}

static BookResponse ReadBook(NpgsqlDataReader reader) =>
    new(reader.GetInt32(0), reader.GetString(1), reader.GetString(2), reader.GetString(3), reader.GetInt32(4));

static async Task InitializeDatabaseAsync(string connectionString)
{
    Exception? lastError = null;
    for (var attempt = 1; attempt <= 15; attempt++)
    {
        try
        {
            await using var db = new NpgsqlConnection(connectionString);
            await db.OpenAsync();
            await using var cmd = new NpgsqlCommand("""
                CREATE TABLE IF NOT EXISTS books (
                    id SERIAL PRIMARY KEY,
                    title VARCHAR(150) NOT NULL,
                    author VARCHAR(100) NOT NULL,
                    genre VARCHAR(50) NOT NULL DEFAULT 'Не указан',
                    year INT NOT NULL CHECK (year BETWEEN 0 AND 2100),
                    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
                );
                INSERT INTO books(title, author, genre, year)
                SELECT 'Мастер и Маргарита', 'Михаил Булгаков', 'Роман', 1967
                WHERE NOT EXISTS (SELECT 1 FROM books);
                """, db);
            await cmd.ExecuteNonQueryAsync();
            return;
        }
        catch (NpgsqlException ex)
        {
            lastError = ex;
            await Task.Delay(TimeSpan.FromSeconds(2));
        }
    }
    throw new InvalidOperationException("Could not connect to PostgreSQL after 15 attempts.", lastError);
}

record BookInput(string? Title, string? Author, string? Genre, int? Year);
record BookResponse(int Id, string Title, string Author, string Genre, int Year);
