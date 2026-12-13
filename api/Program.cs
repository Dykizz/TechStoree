using System.Text;
using System.Text.Json;
using Microsoft.AspNetCore.Authentication.JwtBearer;
using Microsoft.AspNetCore.Authorization;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Diagnostics;
using Microsoft.IdentityModel.Tokens;
using WebBanHang.Api.Common;
using WebBanHang.Api.Data;
using WebBanHang.Api.Middlewares;
using WebBanHang.Api.Services;
using WebBanHang.Api.Services.Caching;
using WebBanHang.Api.Services.Interfaces;
using Microsoft.OpenApi;

// 0. Tự động nạp file .env (nếu có) vào Environment Variables khi chạy local dev
var currentDir = Directory.GetCurrentDirectory();
var candidateEnvPaths = new[]
{
    Path.Combine(currentDir, ".env"),
    Path.Combine(currentDir, "..", ".env"),
    Path.Combine(AppContext.BaseDirectory, ".env"),
    Path.Combine(AppContext.BaseDirectory, "..", "..", "..", "..", ".env")
};

foreach (var envPath in candidateEnvPaths)
{
    if (File.Exists(envPath))
    {
        foreach (var line in File.ReadAllLines(envPath))
        {
            var trimmed = line.Trim();
            if (string.IsNullOrWhiteSpace(trimmed) || trimmed.StartsWith('#')) continue;
            var parts = trimmed.Split('=', 2);
            if (parts.Length == 2)
            {
                var key = parts[0].Trim();
                var val = parts[1].Trim().Trim('"').Trim('\'');
                Environment.SetEnvironmentVariable(key, val);
            }
        }
        break;
    }
}

var builder = WebApplication.CreateBuilder(args);

// 1. Cấu hình DbContext với PostgreSQL Npgsql
var connectionString = builder.Configuration.GetConnectionString("DefaultConnection");
builder.Services.AddDbContext<AppDbContext>(options =>
{
    options.UseNpgsql(connectionString);
    options.ConfigureWarnings(w => w.Ignore(RelationalEventId.PendingModelChangesWarning));
});

// 2. Đăng ký Caching và các Services tầng nghiệp vụ (Dependency Injection)
builder.Services.AddHttpContextAccessor();
builder.Services.AddMemoryCache();
builder.Services.AddSingleton<ICacheService, MemoryCacheService>();
builder.Services.AddScoped<ITokenService, TokenService>();
builder.Services.AddScoped<IAuthService, AuthService>();
builder.Services.AddScoped<IUserService, UserService>();
builder.Services.AddScoped<SupplierService>();
builder.Services.AddScoped<ISupplierService>(sp =>
    new CachedSupplierService(
        sp.GetRequiredService<SupplierService>(),
        sp.GetRequiredService<ICacheService>()));
builder.Services.AddScoped<CategoryService>();
builder.Services.AddScoped<ICategoryService>(sp =>
    new CachedCategoryService(
        sp.GetRequiredService<CategoryService>(),
        sp.GetRequiredService<ICacheService>()));
builder.Services.AddScoped<ProductService>();
builder.Services.AddScoped<IProductService>(sp =>
    new CachedProductService(
        sp.GetRequiredService<ProductService>(),
        sp.GetRequiredService<ICacheService>()));
builder.Services.AddScoped<IPurchaseOrderService, PurchaseOrderService>();
builder.Services.AddScoped<ICartService, CartService>();
builder.Services.AddScoped<IPromotionCampaignService, PromotionCampaignService>();
builder.Services.AddScoped<ProductPromotionService>();
builder.Services.AddScoped<IProductPromotionService>(sp =>
    new CachedProductPromotionService(
        sp.GetRequiredService<ProductPromotionService>(),
        sp.GetRequiredService<ICacheService>()));
builder.Services.AddScoped<IOrderPromotionService, OrderPromotionService>();
builder.Services.AddScoped<VoucherService>();
builder.Services.AddScoped<IVoucherService>(sp =>
    new CachedVoucherService(
        sp.GetRequiredService<VoucherService>(),
        sp.GetRequiredService<ICacheService>()));
builder.Services.AddScoped<IOrderService, OrderService>();
builder.Services.AddScoped<IInvoiceService, InvoiceService>();
builder.Services.AddScoped<ISurveyService, SurveyService>();
builder.Services.AddScoped<RoleService>();
builder.Services.AddScoped<IRoleService>(sp =>
    new CachedRoleService(
        sp.GetRequiredService<RoleService>(),
        sp.GetRequiredService<ICacheService>()));
builder.Services.AddScoped<ICloudinaryService, CloudinaryService>();
builder.Services.AddScoped<IReviewService, ReviewService>();
builder.Services.AddScoped<IStatisticsService, StatisticsService>();
builder.Services.AddScoped<IStatisticsExportService, StatisticsExportService>();
builder.Services.AddScoped<IDashboardService, DashboardService>();



// 3. Cấu hình JSON serializer theo định dạng camelCase & Chuẩn hóa URL route chữ thường
builder.Services.Configure<RouteOptions>(options =>
{
    options.LowercaseUrls = true;
});

builder.Services.AddControllers()
    .AddJsonOptions(options =>
    {
        options.JsonSerializerOptions.PropertyNamingPolicy = JsonNamingPolicy.CamelCase;
    });

// 4. Cấu hình CORS đọc từ biến cấu hình / biến môi trường (ENV: Cors__AllowedOrigins)
var corsOriginsConfig = builder.Configuration["Cors:AllowedOrigins"] ?? "http://localhost:3000,http://localhost:30001,http://localhost:3001";
var allowedOrigins = corsOriginsConfig
    .Split(',', StringSplitOptions.RemoveEmptyEntries | StringSplitOptions.TrimEntries);

builder.Services.AddCors(options =>
{
    options.AddPolicy("AllowClientApps", policy =>
    {
        if (builder.Environment.IsDevelopment())
        {
            policy.SetIsOriginAllowed(_ => true)
                  .AllowAnyHeader()
                  .AllowAnyMethod()
                  .AllowCredentials();
        }
        else
        {
            policy.WithOrigins(allowedOrigins)
                  .AllowAnyHeader()
                  .AllowAnyMethod()
                  .AllowCredentials();
        }
    });
});

// 5. Cấu hình JWT Bearer Authentication & Phân quyền RBAC
var jwtSecretKey = builder.Configuration["Jwt:Key"] ?? "WebBanHang_Super_Secret_Jwt_Security_Key_For_Authentication_2026_SGU_841065";
builder.Services.AddAuthentication(JwtBearerDefaults.AuthenticationScheme)
    .AddJwtBearer(options =>
    {
        options.TokenValidationParameters = new TokenValidationParameters
        {
            ValidateIssuer = true,
            ValidateAudience = true,
            ValidateLifetime = true,
            ValidateIssuerSigningKey = true,
            ValidIssuer = builder.Configuration["Jwt:Issuer"] ?? "WebBanHang_API",
            ValidAudience = builder.Configuration["Jwt:Audience"] ?? "WebBanHang_Client",
            IssuerSigningKey = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(jwtSecretKey))
        };
    });

builder.Services.AddAuthorization();
builder.Services.AddSingleton<IAuthorizationPolicyProvider, PermissionPolicyProvider>();
builder.Services.AddScoped<IAuthorizationHandler, PermissionAuthorizationHandler>();

// 5.1 Danh mục quyền hạn: quét alias [HasPermission] trên endpoint và đồng bộ xuống CSDL.
//     PermissionCatalogState là singleton để tầng nghiệp vụ tra cứu snapshot mà không quét lại.
builder.Services.AddScoped<PermissionCatalogBuilder>();
builder.Services.AddSingleton<PermissionCatalogState>();

// 6. Cấu hình Swagger / OpenAPI kèm XML Documentation & JWT Bearer Authentication
builder.Services.AddEndpointsApiExplorer();
builder.Services.AddSwaggerGen(options =>
{
    var xmlFilename = $"{System.Reflection.Assembly.GetExecutingAssembly().GetName().Name}.xml";
    var xmlPath = Path.Combine(AppContext.BaseDirectory, xmlFilename);
    if (File.Exists(xmlPath))
    {
        options.IncludeXmlComments(xmlPath);
    }


    // Cấu hình định nghĩa bảo mật JWT Bearer cho Swagger
    options.AddSecurityDefinition("Bearer", new OpenApiSecurityScheme
    {
        Name = "Authorization",
        Type = SecuritySchemeType.Http,
        Scheme = "Bearer",
        BearerFormat = "JWT",
        In = ParameterLocation.Header,
        Description = "Nhập Access Token vào đây (Swagger sẽ tự thêm tiền tố 'Bearer '):"
    });

    // Tự động gắn icon ổ khóa 🔒 và yêu cầu Bearer token cho các endpoint có [Authorize]
    options.OperationFilter<WebBanHang.Api.Common.AuthorizeCheckOperationFilter>();

    // Loại bỏ khối Example/Schema rác ở các mã lỗi 4xx, 5xx
    options.OperationFilter<WebBanHang.Api.Common.RemoveErrorSchemasFilter>();
});

var app = builder.Build();

// 7. Kích hoạt Global Exception Handling Middleware đầu tiên trong pipeline
app.UseMiddleware<GlobalExceptionMiddleware>();

// 8. Tự động kiểm tra và thực thi Migration CSDL & Khởi tạo Admin mặc định khi khởi động
using (var scope = app.Services.CreateScope())
{
    var dbContext = scope.ServiceProvider.GetRequiredService<AppDbContext>();
    var catalogBuilder = scope.ServiceProvider.GetRequiredService<PermissionCatalogBuilder>();

    // 8.1 Quét alias phân quyền và đối chiếu với AppPermissions.Catalog. Bước này không cần CSDL
    //     nên đặt ngoài try/catch: cấu hình sai phải làm app dừng ngay thay vì lỗi 403 âm thầm.
    var catalogSnapshot = catalogBuilder.DiscoverAndValidate();
    scope.ServiceProvider.GetRequiredService<PermissionCatalogState>().Initialize(catalogSnapshot);

    // 8.2 Migration CSDL, đồng bộ danh mục quyền và seed dữ liệu mẫu (cần CSDL)
    try
    {
        dbContext.Database.Migrate();

        // CSDL trắng trước khi đồng bộ = lần cài đặt đầu tiên, thời điểm duy nhất được áp
        // bộ quyền mặc định cho vai trò hệ thống.
        var syncResult = await catalogBuilder.SyncToDatabaseAsync(catalogSnapshot);
        var isFirstInstall = syncResult.ExistingCountBefore == 0 && catalogSnapshot.Catalog.Count > 0;

        await DbInitializer.SeedAsync(dbContext, app.Logger, isFirstInstall);
    }
    catch (Exception ex)
    {
        app.Logger.LogWarning(ex, "Chưa thể kết nối hoặc migrate CSDL khi khởi động: {Message}", ex.Message);
    }
}

// 9. Kích hoạt Swagger UI
app.UseSwagger();
app.UseSwaggerUI(c =>
{
    c.SwaggerEndpoint("/swagger/v1/swagger.json", "WebBanHang API v1");
    c.RoutePrefix = "swagger";
});

app.UseCors("AllowClientApps");

app.UseAuthentication();
app.UseAuthorization();

app.MapControllers();

app.Run();
