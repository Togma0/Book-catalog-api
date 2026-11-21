using Microsoft.EntityFrameworkCore;

var builder = WebApplication.CreateBuilder(args);

var connectionString = builder.Configuration["CONNECTION_STRING"]
    ?? "Host=localhost;Port=5432;Database=books;Username=postgres;Password=1234";

builder.Services.AddDbContext<BookDb>(options => options.UseNpgsql(connectionString));

var app = builder.Build();

// Создаём таблицу и добавляем демонстрационные книги при первом запуске.
using (var scope = app.Services.CreateScope())
{
    var db = scope.ServiceProvider.GetRequiredService<BookDb>();
    db.Database.EnsureCreated();

    if (!db.Books.Any())
    {
        db.Books.AddRange(
            new Book { Title = "Мастер и Маргарита", Author = "Михаил Булгаков", Genre = "Роман", Year = 1967 },
            new Book { Title = "Преступление и наказание", Author = "Фёдор Достоевский", Genre = "Роман", Year = 1866 },
            new Book { Title = "1984", Author = "Джордж Оруэлл", Genre = "Антиутопия", Year = 1949 },
            new Book { Title = "Маленький принц", Author = "Антуан де Сент-Экзюпери", Genre = "Сказка", Year = 1943 });
        db.SaveChanges();
        app.Logger.LogInformation("Добавлены стартовые книги");
    }
}

app.MapGet("/health", async (BookDb db) => Results.Ok(new
{
    status = "ok",
    service = "book-catalog-api",
    database = await db.Database.CanConnectAsync() ? "connected" : "unavailable",
    time = DateTime.UtcNow
}));

// READ: все книги
app.MapGet("/books", async (BookDb db) =>
    Results.Ok(await db.Books.OrderBy(b => b.Id).ToListAsync()));

// READ: одна книга
app.MapGet("/books/{id:int}", async (int id, BookDb db) =>
{
    var book = await db.Books.FindAsync(id);
    return book is null
        ? Results.NotFound(new { error = $"Книга {id} не найдена" })
        : Results.Ok(book);
});

// CREATE: добавить книгу
app.MapPost("/books", async (BookInput input, BookDb db) =>
{
    var error = Validate(input);
    if (error is not null) return Results.BadRequest(new { error });

    var book = new Book
    {
        Title = input.Title!.Trim(),
        Author = input.Author!.Trim(),
        Genre = input.Genre ?? "Не указан",
        Year = input.Year ?? DateTime.UtcNow.Year
    };

    db.Books.Add(book);
    await db.SaveChangesAsync();
    return Results.Created($"/books/{book.Id}", book);
});

// UPDATE: изменить книгу
app.MapPut("/books/{id:int}", async (int id, BookInput input, BookDb db) =>
{
    var book = await db.Books.FindAsync(id);
    if (book is null) return Results.NotFound(new { error = $"Книга {id} не найдена" });

    var error = Validate(input);
    if (error is not null) return Results.BadRequest(new { error });

    book.Title = input.Title!.Trim();
    book.Author = input.Author!.Trim();
    book.Genre = input.Genre ?? book.Genre;
    book.Year = input.Year ?? book.Year;
    await db.SaveChangesAsync();
    return Results.Ok(book);
});

// DELETE: удалить книгу
app.MapDelete("/books/{id:int}", async (int id, BookDb db) =>
{
    var book = await db.Books.FindAsync(id);
    if (book is null) return Results.NotFound(new { error = $"Книга {id} не найдена" });

    db.Books.Remove(book);
    await db.SaveChangesAsync();
    return Results.NoContent();
});

app.Run();

static string? Validate(BookInput input)
{
    if (string.IsNullOrWhiteSpace(input.Title)) return "Поле title обязательно";
    if (string.IsNullOrWhiteSpace(input.Author)) return "Поле author обязательно";
    if (input.Year is < 0 or > 2100) return "Поле year должно быть от 0 до 2100";
    return null;
}

class Book
{
    public int Id { get; set; }
    public string Title { get; set; } = "";
    public string Author { get; set; } = "";
    public string Genre { get; set; } = "";
    public int Year { get; set; }
}

record BookInput(string? Title, string? Author, string? Genre, int? Year);

class BookDb(DbContextOptions<BookDb> options) : DbContext(options)
{
    public DbSet<Book> Books => Set<Book>();

    protected override void OnModelCreating(ModelBuilder modelBuilder)
    {
        modelBuilder.Entity<Book>(e =>
        {
            e.ToTable("books");
            e.Property(b => b.Title).HasMaxLength(150).IsRequired();
            e.Property(b => b.Author).HasMaxLength(100).IsRequired();
            e.Property(b => b.Genre).HasMaxLength(50);
        });
    }
}
