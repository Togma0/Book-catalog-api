using System.Net;
using Npgsql;

var builder = WebApplication.CreateBuilder(args);

// OpenAPI + Swagger UI: interactive API documentation for local development/demo.
builder.Services.AddEndpointsApiExplorer();
builder.Services.AddSwaggerGen(options =>
{
    options.SwaggerDoc("v1", new Microsoft.OpenApi.Models.OpenApiInfo
    {
        Title = "Loan Service API",
        Version = "v1",
        Description = "Book Catalog microservice API. Try endpoints directly from Swagger UI."
    });
});
var connectionString = builder.Configuration["CONNECTION_STRING"]
    ?? throw new InvalidOperationException("CONNECTION_STRING is required.");

builder.Services.AddHttpClient("catalog", client =>
{
    client.BaseAddress = new Uri(builder.Configuration["CATALOG_URL"] ?? "http://catalog-service:8080");
    client.Timeout = TimeSpan.FromSeconds(5);
});
builder.Services.AddHttpClient("members", client =>
{
    client.BaseAddress = new Uri(builder.Configuration["MEMBER_URL"] ?? "http://member-service:8080");
    client.Timeout = TimeSpan.FromSeconds(5);
});

var app = builder.Build();

// Keep Swagger available in the container so the API can be demonstrated in class.
app.UseSwagger();
app.UseSwaggerUI(options =>
{
    options.SwaggerEndpoint("/swagger/v1/swagger.json", "Loan Service API v1");
    options.RoutePrefix = "swagger";
});
await InitializeDatabaseAsync(connectionString);

app.MapGet("/", () => Results.Ok(new
{
    service = "loan-service",
    description = "Book loans API; validates books and members through their services",
    endpoints = new[] { "GET /health", "GET /loans", "POST /loans", "POST /loans/{id}/return" }
}));
app.MapGet("/health", () => Results.Ok(new { service = "loan-service", status = "healthy" }))
    .WithTags("System")
    .WithSummary("Health check");

app.MapGet("/loans", async (CancellationToken ct) =>
{
    await using var db = new NpgsqlConnection(connectionString);
    await db.OpenAsync(ct);
    await using var cmd = new NpgsqlCommand(
        "SELECT id, book_id, member_id, created_at, returned_at, status FROM loans ORDER BY id DESC", db);
    await using var reader = await cmd.ExecuteReaderAsync(ct);
    var loans = new List<LoanResponse>();
    while (await reader.ReadAsync(ct)) loans.Add(ReadLoan(reader));
    return Results.Ok(loans);
});

app.MapPost("/loans", async (LoanInput input, IHttpClientFactory clients, CancellationToken ct) =>
{
    if (input.BookId <= 0 || input.MemberId <= 0)
        return Results.ValidationProblem(new Dictionary<string, string[]> {
            ["ids"] = new[] { "bookId and memberId must be positive integers." }
        });

    try
    {
        using var bookResponse = await clients.CreateClient("catalog").GetAsync($"/books/{input.BookId}", ct);
        if (bookResponse.StatusCode == HttpStatusCode.NotFound)
            return Results.BadRequest(new { error = "Book does not exist.", validatedBy = "catalog-service" });
        if (!bookResponse.IsSuccessStatusCode)
            return Results.StatusCode(StatusCodes.Status502BadGateway);

        using var memberResponse = await clients.CreateClient("members").GetAsync($"/members/{input.MemberId}", ct);
        if (memberResponse.StatusCode == HttpStatusCode.NotFound)
            return Results.BadRequest(new { error = "Member does not exist.", validatedBy = "member-service" });
        if (!memberResponse.IsSuccessStatusCode)
            return Results.StatusCode(StatusCodes.Status502BadGateway);

        await using var db = new NpgsqlConnection(connectionString);
        await db.OpenAsync(ct);
        await using var cmd = new NpgsqlCommand(
            "INSERT INTO loans(book_id, member_id) VALUES (@bookId, @memberId) " +
            "RETURNING id, book_id, member_id, created_at, returned_at, status", db);
        cmd.Parameters.AddWithValue("bookId", input.BookId);
        cmd.Parameters.AddWithValue("memberId", input.MemberId);
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        await reader.ReadAsync(ct);
        var loan = ReadLoan(reader);
        return Results.Created($"/loans/{loan.Id}", new
        {
            loan.Id, loan.BookId, loan.MemberId, loan.CreatedAt, loan.ReturnedAt, loan.Status,
            validatedBy = new[] { "catalog-service", "member-service" }
        });
    }
    catch (HttpRequestException)
    {
        return Results.Problem(title: "A dependent service is unavailable.",
            detail: "Loan Service could not reach Catalog Service or Member Service.",
            statusCode: StatusCodes.Status503ServiceUnavailable);
    }
    catch (TaskCanceledException) when (!ct.IsCancellationRequested)
    {
        return Results.Problem(title: "A dependent service timed out.",
            statusCode: StatusCodes.Status503ServiceUnavailable);
    }
});

app.MapPost("/loans/{id:int}/return", async (int id, CancellationToken ct) =>
{
    await using var db = new NpgsqlConnection(connectionString);
    await db.OpenAsync(ct);
    await using (var cmd = new NpgsqlCommand(
        "UPDATE loans SET status='returned', returned_at=NOW() " +
        "WHERE id=@id AND status='active' " +
        "RETURNING id, book_id, member_id, created_at, returned_at, status", db))
    {
        cmd.Parameters.AddWithValue("id", id);
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        if (await reader.ReadAsync(ct)) return Results.Ok(ReadLoan(reader));
    }

    await using var check = new NpgsqlCommand("SELECT status FROM loans WHERE id=@id", db);
    check.Parameters.AddWithValue("id", id);
    var status = await check.ExecuteScalarAsync(ct);
    return status is null
        ? Results.NotFound(new { error = "Loan not found.", loanId = id })
        : Results.Conflict(new { error = "Loan has already been returned.", loanId = id });
});

app.Run();

static LoanResponse ReadLoan(NpgsqlDataReader reader) =>
    new(reader.GetInt32(0), reader.GetInt32(1), reader.GetInt32(2),
        reader.GetDateTime(3), reader.IsDBNull(4) ? null : reader.GetDateTime(4), reader.GetString(5));

static async Task InitializeDatabaseAsync(string connectionString)
{
    Exception? lastError = null;
    for (var attempt = 1; attempt <= 15; attempt++)
    {
        try
        {
            await using var db = new NpgsqlConnection(connectionString);
            await db.OpenAsync();
            await using var cmd = new NpgsqlCommand(@"
                CREATE TABLE IF NOT EXISTS loans (
                    id SERIAL PRIMARY KEY,
                    book_id INT NOT NULL,
                    member_id INT NOT NULL,
                    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
                    returned_at TIMESTAMPTZ NULL,
                    status VARCHAR(20) NOT NULL DEFAULT 'active'
                        CHECK (status IN ('active', 'returned'))
                );
                ALTER TABLE loans ADD COLUMN IF NOT EXISTS returned_at TIMESTAMPTZ NULL;
            ", db);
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

record LoanInput(int BookId, int MemberId);
record LoanResponse(int Id, int BookId, int MemberId, DateTime CreatedAt, DateTime? ReturnedAt, string Status);
