using Microsoft.EntityFrameworkCore;
using WebBanHang.Api.Common;
using WebBanHang.Api.Data;
using WebBanHang.Api.DTOs.PurchaseOrders;
using WebBanHang.Api.Exceptions;
using WebBanHang.Api.Extensions;
using WebBanHang.Api.Models;
using WebBanHang.Api.Services.Caching;
using WebBanHang.Api.Services.Interfaces;

namespace WebBanHang.Api.Services;

public class PurchaseOrderService(AppDbContext context, ICacheService cache) : IPurchaseOrderService
{
    // Khớp giới hạn decimal(12,0) của purchase_orders.total_cost và purchase_order_items.import_price
    private const decimal MaxMonetaryAmount = 999_999_999_999m;

    public async Task<PagedResult<PurchaseOrderBaseDto>> GetPurchaseOrdersAsync(PurchaseOrderQueryFilter filter)
    {
        IQueryable<PurchaseOrder> query = context.PurchaseOrders
            .IgnoreQueryFilters()
            .AsNoTracking()
            .Include(po => po.Supplier)
            .Include(po => po.CreatedByUser)
            .Include(po => po.Items);

        if (!string.IsNullOrWhiteSpace(filter.Search))
        {
            var search = filter.Search.Trim().ToLower();
            query = query.Where(po =>
                po.PoCode.ToLower().Contains(search) ||
                (po.Supplier != null && po.Supplier.SupplierName.ToLower().Contains(search)) ||
                (po.Note != null && po.Note.ToLower().Contains(search)));
        }

        if (filter.Status.HasValue)
        {
            query = query.Where(po => po.Status == filter.Status.Value);
        }

        if (filter.SupplierId.HasValue)
        {
            query = query.Where(po => po.SupplierId == filter.SupplierId.Value);
        }

        if (filter.FromDate.HasValue)
        {
            var fromUtc = DateTimeHelper.NormalizeFilterFromUtc(filter.FromDate.Value);
            query = query.Where(po => po.CreatedAt >= fromUtc);
        }

        if (filter.ToDate.HasValue)
        {
            var toUtc = DateTimeHelper.NormalizeFilterToUtc(filter.ToDate.Value);
            query = query.Where(po => po.CreatedAt <= toUtc);
        }

        query = filter.SortBy?.ToLower() switch
        {
            "code" => filter.IsAscending ? query.OrderBy(po => po.PoCode) : query.OrderByDescending(po => po.PoCode),
            "status" => filter.IsAscending ? query.OrderBy(po => po.Status) : query.OrderByDescending(po => po.Status),
            "totalcost" => filter.IsAscending ? query.OrderBy(po => po.TotalCost) : query.OrderByDescending(po => po.TotalCost),
            _ => filter.IsAscending ? query.OrderBy(po => po.CreatedAt) : query.OrderByDescending(po => po.CreatedAt)
        };

        return await query.ToPagedResultAsync(filter, po => po.ToPurchaseOrderBaseDto());
    }

    public async Task<PurchaseOrderDetailDto> GetPurchaseOrderByIdAsync(int id)
    {
        var po = await context.PurchaseOrders
            .IgnoreQueryFilters()
            .AsNoTracking()
            .Include(po => po.Supplier)
            .Include(po => po.CreatedByUser)
            .Include(po => po.Items)
                .ThenInclude(i => i.Variant)
                    .ThenInclude(v => v!.Product)
            .FirstOrDefaultAsync(po => po.PurchaseOrderId == id)
            ?? throw new NotFoundException($"Không tìm thấy phiếu nhập hàng với mã ID: {id}.");

        return po.ToPurchaseOrderDetailDto();
    }

    public async Task<PurchaseOrderDetailDto> CreatePurchaseOrderAsync(int currentUserId, PurchaseOrderCreateRequestDto dto)
    {
        await EnsureActiveOperatorAsync(currentUserId, "lập phiếu nhập hàng");
        await ValidateSupplierForCreateAsync(dto.SupplierId);

        var now = DateTime.UtcNow;
        var isCompleted = dto.Status == PurchaseOrderStatus.COMPLETED;

        using var transaction = await context.Database.BeginTransactionAsync();
        try
        {
            var variants = await ValidateAndGetVariantsAsync(dto.Items.Select(i => i.VariantId), lockForUpdate: isCompleted);
            var variantMap = variants.ToDictionary(v => v.VariantId);
            ValidatePurchaseOrderItems(dto.Items, variantMap);
            var totalCost = CalculateAndValidateTotalCost(dto.Items);

            var po = new PurchaseOrder
            {
                PoCode = await GenerateUniquePoCodeAsync(now),
                SupplierId = dto.SupplierId,
                CreatedByUserId = currentUserId,
                TotalCost = totalCost,
                Status = dto.Status,
                Note = dto.Note,
                CreatedAt = now
            };

            PopulateItemsAndApplyStock(po, dto.Items, variantMap, applyStock: isCompleted);

            context.PurchaseOrders.Add(po);
            await context.SaveChangesAsync();
            await transaction.CommitAsync();

            if (isCompleted)
            {
                cache.RemoveByPrefix(CacheKeys.Products.Prefix);
            }

            return await GetPurchaseOrderByIdAsync(po.PurchaseOrderId);
        }
        catch
        {
            await transaction.RollbackAsync();
            throw;
        }
    }

    public async Task<PurchaseOrderDetailDto> UpdatePurchaseOrderAsync(int currentUserId, int id, PurchaseOrderUpdateRequestDto dto)
    {
        await EnsureActiveOperatorAsync(currentUserId, "cập nhật phiếu nhập hàng");

        var isCompleting = dto.Status == PurchaseOrderStatus.COMPLETED;

        using var transaction = await context.Database.BeginTransactionAsync();
        try
        {
            // Khóa dòng phiếu nhập trước khi đọc trạng thái nhằm chặn duyệt trùng đồng thời
            var po = await context.PurchaseOrders
                .FromSqlInterpolated($"SELECT * FROM purchase_orders WHERE purchase_order_id = {id} FOR UPDATE")
                .FirstOrDefaultAsync()
                ?? throw new NotFoundException($"Không tìm thấy phiếu nhập hàng với mã ID: {id}.");

            if (po.Status == PurchaseOrderStatus.COMPLETED)
            {
                throw new BadRequestException("Phiếu nhập đã hoàn thành (COMPLETED), không được phép chỉnh sửa.");
            }

            await ValidateSupplierForUpdateAsync(dto.SupplierId, po.SupplierId, isCompleting);

            var variants = await ValidateAndGetVariantsAsync(dto.Items.Select(i => i.VariantId), lockForUpdate: isCompleting);
            var variantMap = variants.ToDictionary(v => v.VariantId);
            ValidatePurchaseOrderItems(dto.Items, variantMap);
            var totalCost = CalculateAndValidateTotalCost(dto.Items);

            // Tải chi tiết cũ sau khi giữ khóa (tách khỏi FOR UPDATE để tránh PostgreSQL báo lỗi outer join)
            await context.Entry(po).Collection(p => p.Items).LoadAsync();

            po.SupplierId = dto.SupplierId;
            po.Note = dto.Note;
            po.TotalCost = totalCost;

            context.PurchaseOrderItems.RemoveRange(po.Items);
            po.Items.Clear();

            PopulateItemsAndApplyStock(po, dto.Items, variantMap, applyStock: isCompleting);
            po.Status = dto.Status;

            await context.SaveChangesAsync();
            await transaction.CommitAsync();

            if (isCompleting)
            {
                cache.RemoveByPrefix(CacheKeys.Products.Prefix);
            }

            return await GetPurchaseOrderByIdAsync(po.PurchaseOrderId);
        }
        catch
        {
            await transaction.RollbackAsync();
            throw;
        }
    }

    public async Task DeletePurchaseOrderAsync(int currentUserId, int id)
    {
        await EnsureActiveOperatorAsync(currentUserId, "xóa phiếu nhập hàng");

        using var transaction = await context.Database.BeginTransactionAsync();
        try
        {
            var po = await context.PurchaseOrders
                .FromSqlInterpolated($"SELECT * FROM purchase_orders WHERE purchase_order_id = {id} FOR UPDATE")
                .FirstOrDefaultAsync()
                ?? throw new NotFoundException($"Không tìm thấy phiếu nhập hàng với mã ID: {id}.");

            if (po.Status != PurchaseOrderStatus.DRAFT)
            {
                throw new BadRequestException("Chỉ được phép xóa phiếu nhập ở trạng thái bản nháp (DRAFT). Phiếu đã hoàn thành không thể xóa.");
            }

            context.PurchaseOrders.Remove(po);
            await context.SaveChangesAsync();
            await transaction.CommitAsync();
        }
        catch
        {
            await transaction.RollbackAsync();
            throw;
        }
    }

    private async Task EnsureActiveOperatorAsync(int currentUserId, string actionDescription)
    {
        var user = await context.Users
            .AsNoTracking()
            .FirstOrDefaultAsync(u => u.UserId == currentUserId)
            ?? throw new UnauthorizedException($"Không tìm thấy thông tin tài khoản người {actionDescription}.");

        if (user.IsLocked)
        {
            throw new ForbiddenException($"Tài khoản của bạn đã bị khóa, không thể {actionDescription}.");
        }
    }

    private async Task<Supplier> GetSupplierOrThrowAsync(int supplierId)
        => await context.Suppliers.IgnoreQueryFilters()
            .AsNoTracking()
            .FirstOrDefaultAsync(s => s.SupplierId == supplierId)
            ?? throw new NotFoundException($"Không tìm thấy nhà cung cấp với mã ID: {supplierId}.");

    private async Task ValidateSupplierForCreateAsync(int supplierId)
    {
        var supplier = await GetSupplierOrThrowAsync(supplierId);
        if (supplier.DeletedAt != null)
        {
            throw new NotFoundException($"Không tìm thấy nhà cung cấp với mã ID: {supplierId}.");
        }
        if (!supplier.IsActive)
        {
            throw new BadRequestException("Không thể tạo phiếu nhập hàng vì nhà cung cấp này đã ngừng hợp tác!");
        }
    }

    private async Task ValidateSupplierForUpdateAsync(int newSupplierId, int existingSupplierId, bool isCompleting)
    {
        var supplier = await GetSupplierOrThrowAsync(newSupplierId);
        var isChangingSupplier = newSupplierId != existingSupplierId;

        if (isChangingSupplier)
        {
            if (supplier.DeletedAt != null)
            {
                throw new NotFoundException($"Không tìm thấy nhà cung cấp với mã ID: {newSupplierId}.");
            }
            if (!supplier.IsActive)
            {
                throw new BadRequestException("Không thể chọn nhà cung cấp này vì đang ở trạng thái ngừng hợp tác!");
            }
        }

        if (isCompleting)
        {
            if (supplier.DeletedAt != null)
            {
                throw new BadRequestException("Không thể hoàn thành phiếu nhập hàng vì nhà cung cấp này đã bị xóa khỏi hệ thống. Vui lòng đổi sang nhà cung cấp đang hoạt động trước khi duyệt phiếu.");
            }
            if (!supplier.IsActive)
            {
                throw new BadRequestException("Không thể hoàn thành phiếu nhập hàng vì nhà cung cấp này đã ngừng hợp tác. Vui lòng đổi sang nhà cung cấp đang hoạt động trước khi duyệt phiếu.");
            }
        }
    }

    private async Task<string> GenerateUniquePoCodeAsync(DateTime utcNow)
    {
        string poCode;
        do
        {
            var suffix = Guid.NewGuid().ToString("N")[..6].ToUpperInvariant();
            poCode = $"PO-{utcNow:yyyyMMdd}-{suffix}";
        }
        while (await context.PurchaseOrders.AnyAsync(p => p.PoCode == poCode));
        return poCode;
    }

    private static void PopulateItemsAndApplyStock(
        PurchaseOrder po,
        IEnumerable<PurchaseOrderItemCreateRequestDto> items,
        IReadOnlyDictionary<int, ProductVariant> variantMap,
        bool applyStock)
    {
        foreach (var itemDto in items)
        {
            po.Items.Add(new PurchaseOrderItem
            {
                PurchaseOrderId = po.PurchaseOrderId,
                VariantId = itemDto.VariantId,
                ImportPrice = itemDto.ImportPrice,
                Quantity = itemDto.Quantity
            });

            if (applyStock)
            {
                ApplyCompletedPurchaseOrderItem(variantMap[itemDto.VariantId], itemDto);
            }
        }
    }

    private async Task<List<ProductVariant>> ValidateAndGetVariantsAsync(IEnumerable<int> variantIdList, bool lockForUpdate = false)
    {
        var sortedVariantIds = variantIdList.Distinct().OrderBy(id => id).ToArray();
        if (sortedVariantIds.Length == 0)
        {
            return [];
        }

        // Khóa dòng theo thứ tự variant_id tăng dần để tránh deadlock khi nhiều luồng nhập/bán chạy song song
        var variants = lockForUpdate
            ? await context.ProductVariants
                .FromSqlInterpolated($"SELECT * FROM product_variants WHERE variant_id = ANY({sortedVariantIds}) ORDER BY variant_id FOR UPDATE")
                .ToListAsync()
            : await context.ProductVariants
                .Where(v => sortedVariantIds.Contains(v.VariantId))
                .ToListAsync();

        var missingIds = sortedVariantIds.Except(variants.Select(v => v.VariantId)).ToList();
        if (missingIds.Count > 0)
        {
            throw new NotFoundException($"Không tìm thấy các biến thể sản phẩm có mã: {string.Join(", ", missingIds)}.");
        }

        var inactiveVariants = variants.Where(v => !v.IsActive).ToList();
        if (inactiveVariants.Count > 0)
        {
            var names = string.Join(", ", inactiveVariants.Select(v => v.VariantName));
            throw new BadRequestException($"Các biến thể sau đã ngưng kinh doanh, không thể nhập hàng: {names}.");
        }

        await EnsureParentProductsActiveAsync(variants);
        return variants;
    }

    private async Task EnsureParentProductsActiveAsync(IReadOnlyCollection<ProductVariant> variants)
    {
        // Tách query riêng thay vì Include để không đụng Outer Join với FOR UPDATE
        var productIds = variants.Select(v => v.ProductId).Distinct().ToList();
        var inactiveProducts = await context.Products
            .AsNoTracking()
            .Where(p => productIds.Contains(p.ProductId) && !p.IsActive)
            .Select(p => new { p.ProductId, p.ProductName })
            .ToDictionaryAsync(p => p.ProductId, p => p.ProductName);

        var variantsOfInactiveProducts = variants
            .Where(v => inactiveProducts.ContainsKey(v.ProductId))
            .ToList();
        if (variantsOfInactiveProducts.Count > 0)
        {
            var names = string.Join(", ", variantsOfInactiveProducts
                .Select(v => $"{inactiveProducts[v.ProductId]} ({v.VariantName})"));
            throw new BadRequestException($"Các sản phẩm sau đã ngưng kinh doanh, không thể nhập hàng: {names}.");
        }
    }

    private static void ValidatePurchaseOrderItems(
        IEnumerable<PurchaseOrderItemCreateRequestDto> items,
        IReadOnlyDictionary<int, ProductVariant> variantMap)
    {
        var seenVariantIds = new HashSet<int>();
        foreach (var itemDto in items)
        {
            var variant = variantMap[itemDto.VariantId];
            if (!seenVariantIds.Add(itemDto.VariantId))
            {
                throw new BadRequestException(
                    $"Phát hiện biến thể \"{variant.VariantName}\" bị trùng lặp trong cùng phiếu nhập. Vui lòng gộp số lượng vào 1 dòng.");
            }

            if (itemDto.ImportPrice <= 0)
            {
                throw new BadRequestException(
                    $"Đơn giá nhập của \"{variant.VariantName}\" phải lớn hơn 0.");
            }

            if (itemDto.ImportPrice != Math.Truncate(itemDto.ImportPrice))
            {
                throw new BadRequestException(
                    $"Đơn giá nhập của \"{variant.VariantName}\" phải là số nguyên VNĐ (không chứa phần thập phân).");
            }
        }
    }

    private static decimal CalculateAndValidateTotalCost(IEnumerable<PurchaseOrderItemCreateRequestDto> items)
    {
        decimal totalCost = 0m;
        foreach (var item in items)
        {
            var lineTotal = item.ImportPrice * item.Quantity;
            if (lineTotal > MaxMonetaryAmount || totalCost > MaxMonetaryAmount - lineTotal)
            {
                throw new BadRequestException(
                    $"Tổng giá trị phiếu nhập vượt quá giới hạn tối đa cho phép ({MaxMonetaryAmount:N0} ₫). Vui lòng kiểm tra lại đơn giá hoặc tách thành nhiều phiếu.");
            }
            totalCost += lineTotal;
        }
        return totalCost;
    }

    private static void ApplyCompletedPurchaseOrderItem(
        ProductVariant variant,
        PurchaseOrderItemCreateRequestDto itemDto)
    {
        var oldStock = Math.Max(0, variant.StockQuantity);
        var oldCost = Math.Max(0m, variant.CostPrice);

        decimal newCostPrice;
        if (oldStock == 0 || oldCost == 0m)
        {
            // Lần nhập đầu tiên (hoặc biến thể chưa có giá vốn) -> Giá vốn bằng đúng đơn giá nhập lô mới
            newCostPrice = itemDto.ImportPrice;
        }
        else
        {
            // Bình quân gia quyền liên hoàn (Moving Average Cost)
            var totalInventoryValue = (oldStock * oldCost) + (itemDto.Quantity * itemDto.ImportPrice);
            newCostPrice = Math.Round(
                totalInventoryValue / (oldStock + itemDto.Quantity),
                0,
                MidpointRounding.AwayFromZero);
        }

        variant.CostPrice = newCostPrice;
        variant.StockQuantity += itemDto.Quantity;
    }
}
