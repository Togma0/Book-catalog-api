using Npgsql;

var builder = WebApplication.CreateBuilder(args);

// OpenAPI + Swagger UI: interactive API documentation for local development/demo.
builder.Services.AddEndpointsApiExplorer();
builder.Services.AddSwaggerGen(options =>
{
    options.SwaggerDoc("v1", new Microsoft.OpenApi.Models.OpenApiInfo
    {
        Title = "Member Service API",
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
    options.SwaggerEndpoint("/swagger/v1/swagger.json", "Member Service API v1");
    options.RoutePrefix = "swagger";
});

await InitializeDatabaseAsync(connectionString);

app.MapGet("/", () => Results.Ok(new
{
    service = "member-service",
    description = "Library members API",
    endpoints = new[] { "GET /health", "GET /members", "GET /members/{id}", "POST /members", "DELETE /members/{id}" }
}));

app.MapGet("/health", () => Results.Ok(new { service = "member-service", status = "healthy" }))
    .WithTags("System")
    .WithSummary("Health check");

app.MapGet("/members", async (CancellationToken ct) =>
{
    await using var db = new NpgsqlConnection(connectionString);
    await db.OpenAsync(ct);
    await using var cmd = new NpgsqlCommand("SELECT id, name, email FROM members ORDER BY id", db);
    await using var reader = await cmd.ExecuteReaderAsync(ct);
    var members = new List<MemberResponse>();
    while (await reader.ReadAsync(ct))
        members.Add(new MemberResponse(reader.GetInt32(0), reader.GetString(1), reader.GetString(2)));
    return Results.Ok(members);
});

app.MapGet("/members/{id:int}", async (int id, CancellationToken ct) =>
{
    await using var db = new NpgsqlConnection(connectionString);
    await db.OpenAsync(ct);
    await using var cmd = new NpgsqlCommand("SELECT id, name, email FROM members WHERE id=@id", db);
    cmd.Parameters.AddWithValue("id", id);
    await using var reader = await cmd.ExecuteReaderAsync(ct);
    return await reader.ReadAsync(ct)
        ? (IResult)Results.Ok(new MemberResponse(reader.GetInt32(0), reader.GetString(1), reader.GetString(2)))
        : Results.NotFound(new { error = "Member not found", memberId = id });
});

app.MapDelete("/members/{id:int}", async (int id, CancellationToken ct) =>
{
    await using var db = new NpgsqlConnection(connectionString);
    await db.OpenAsync(ct);
    await using var cmd = new NpgsqlCommand("DELETE FROM members WHERE id=@id", db);
    cmd.Parameters.AddWithValue("id", id);
    return await cmd.ExecuteNonQueryAsync(ct) > 0
        ? Results.NoContent()
        : Results.NotFound(new { error = "Member not found", memberId = id });
});

app.MapPost("/members", async (MemberInput input, CancellationToken ct) =>
{
    if (string.IsNullOrWhiteSpace(input.Name) || input.Name.Length > 120)
        return Results.ValidationProblem(new Dictionary<string, string[]> { ["name"] = ["Name is required and must be 120 characters or fewer."] });
    if (string.IsNullOrWhiteSpace(input.Email) || input.Email.Length > 160 || !input.Email.Contains('@'))
        return Results.ValidationProblem(new Dictionary<string, string[]> { ["email"] = ["A valid email is required (maximum 160 characters)."] });

    await using var db = new NpgsqlConnection(connectionString);
    await db.OpenAsync(ct);
    await using var cmd = new NpgsqlCommand("""
        INSERT INTO members(name, email)
        VALUES (@name, @email)
        RETURNING id, name, email
        """, db);
    cmd.Parameters.AddWithValue("name", input.Name.Trim());
    cmd.Parameters.AddWithValue("email", input.Email.Trim().ToLowerInvariant());
    try
    {
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        await reader.ReadAsync(ct);
        var member = new MemberResponse(reader.GetInt32(0), reader.GetString(1), reader.GetString(2));
        return Results.Created($"/members/{member.Id}", member);
    }
    catch (PostgresException ex) when (ex.SqlState == PostgresErrorCodes.UniqueViolation)
    {
        return Results.Conflict(new { error = "A member with this email already exists." });
    }
});

app.Run();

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
                CREATE TABLE IF NOT EXISTS members (
                    id SERIAL PRIMARY KEY,
                    name VARCHAR(120) NOT NULL,
                    email VARCHAR(160) NOT NULL UNIQUE,
                    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
                );
                INSERT INTO members(name, email)
                VALUES ('Тестовый читатель', 'reader@example.com')
                ON CONFLICT(email) DO NOTHING;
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

record MemberInput(string? Name, string? Email);
record MemberResponse(int Id, string Name, string Email);
