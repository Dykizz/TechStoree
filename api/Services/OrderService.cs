using Microsoft.EntityFrameworkCore;
using WebBanHang.Api.Common;
using WebBanHang.Api.Data;
using WebBanHang.Api.DTOs.Orders;
using WebBanHang.Api.DTOs.Vouchers;
using WebBanHang.Api.Enums;
using WebBanHang.Api.Exceptions;
using WebBanHang.Api.Extensions;
using WebBanHang.Api.Models;
using WebBanHang.Api.Services.Caching;
using WebBanHang.Api.Services.Interfaces;

namespace WebBanHang.Api.Services;

public class OrderService(
    AppDbContext dbContext,
    IVoucherService voucherService,
    IInvoiceService invoiceService,
    ICacheService cache) : IOrderService
{
    public async Task<CheckoutPreviewDto> PreviewCheckoutAsync(int userId, CheckoutPreviewRequestDto request)
    {
        var now = DateTime.UtcNow;

        var (lines, _, _) = await ResolveCheckoutLinesAsync(
            userId,
            request.CartItemIds,
            request.DirectItem,
            trackCartForRemoval: false);

        return await BuildCheckoutPreviewAsync(lines, request.VoucherCode, userId, now);
    }

    public async Task<CheckoutPreviewDto> PreviewAdminOrderAsync(StaffOrderPreviewRequestDto request)
    {
        if (request.Items == null || request.Items.Count == 0)
        {
            throw new BadRequestException("Đơn hàng phải có ít nhất một sản phẩm.");
        }

        if (request.CustomerUserId.HasValue)
        {
            var customerExists = await dbContext.Users
                .AsNoTracking()
                .AnyAsync(u => u.UserId == request.CustomerUserId.Value);

            if (!customerExists)
            {
                throw new BadRequestException($"Không tìm thấy tài khoản khách hàng (ID = {request.CustomerUserId.Value}).");
            }
        }

        var lines = await ResolveAdminOrderLinesAsync(request.Items);
        return await BuildCheckoutPreviewAsync(
            lines.Select(l => (l.Variant, l.Quantity, (int?)null)),
            request.VoucherCode,
            request.CustomerUserId,
            DateTime.UtcNow);
    }

    private async Task<CheckoutPreviewDto> BuildCheckoutPreviewAsync(
        IEnumerable<(ProductVariant Variant, int Quantity, int? CartItemId)> lines,
        string? rawVoucherCode,
        int? customerUserId,
        DateTime now)
    {
        var lineList = lines.ToList();
        var previewItems = new List<CheckoutItemPreviewDto>(lineList.Count);

        foreach (var (variant, quantity, cartItemId) in lineList)
        {
            var (unitPrice, promoDiscount, promoId, promoName) = CalculateItemPricing(variant, now);

            previewItems.Add(new CheckoutItemPreviewDto
            {
                CartItemId = cartItemId ?? 0,
                VariantId = variant.VariantId,
                ProductId = variant.ProductId,
                ProductName = variant.Product?.ProductName ?? variant.VariantName,
                VariantName = variant.VariantName,
                ImageUrl = variant.GetDisplayImageUrl(),
                OriginalPrice = variant.Price,
                UnitPrice = unitPrice,
                PromotionId = promoId,
                PromotionName = promoName,
                PromotionDiscount = promoDiscount,
                Quantity = quantity,
                StockQuantity = variant.StockQuantity
            });
        }

        decimal subtotal = previewItems.Sum(i => i.TotalPrice);
        var (orderPromo, orderPromoDiscount) = await ResolveBestOrderPromotionAsync(subtotal, now);
        decimal amountAfterOrderPromo = Math.Max(0, subtotal - orderPromoDiscount);

        decimal voucherDiscount = 0;
        string? voucherCode = null;
        string? voucherTitle = null;
        string? voucherMsg = null;

        if (!string.IsNullOrWhiteSpace(rawVoucherCode))
        {
            if (!customerUserId.HasValue)
            {
                voucherMsg = "Khách vãng lai (chưa chọn tài khoản) không thể áp dụng mã giảm giá.";
            }
            else
            {
                var applyResult = await voucherService.ApplyVoucherAsync(new ApplyVoucherRequestDto
                {
                    Code = rawVoucherCode,
                    SubtotalAmount = amountAfterOrderPromo,
                    SubtotalBeforeOrderPromo = orderPromoDiscount > 0 ? subtotal : null
                }, customerUserId.Value);

                voucherMsg = applyResult.Message;
                if (applyResult.IsValid)
                {
                    voucherCode = applyResult.Code;
                    voucherTitle = applyResult.Title;
                    voucherDiscount = Math.Min(applyResult.DiscountAmount, amountAfterOrderPromo);
                }
            }
        }

        decimal totalAmount = Math.Max(0, amountAfterOrderPromo - voucherDiscount);

        return new CheckoutPreviewDto
        {
            Items = previewItems,
            OrderPromotionId = orderPromo?.OrderPromotionId,
            OrderPromotionName = orderPromo?.Name,
            OrderPromotionDiscountAmount = orderPromoDiscount,
            VoucherCode = voucherCode,
            VoucherTitle = voucherTitle,
            VoucherDiscountAmount = voucherDiscount,
            TotalAmount = totalAmount,
            VoucherMessage = voucherMsg
        };
    }

    // Chọn 1 chương trình khuyến mãi tự động theo mức hóa đơn (OrderPromotion) tốt nhất
    private async Task<(OrderPromotion? Promotion, decimal DiscountAmount)> ResolveBestOrderPromotionAsync(
        decimal subtotal,
        DateTime now)
    {
        if (subtotal <= 0)
        {
            return (null, 0m);
        }

        var candidates = await dbContext.OrderPromotions
            .Include(p => p.Campaign)
            .AsNoTracking()
            .Where(p => p.IsActive &&
                        p.Campaign.IsActive &&
                        p.Campaign.StartDate <= now &&
                        p.Campaign.EndDate >= now &&
                        p.MinOrderValue <= subtotal)
            .ToListAsync();

        if (candidates.Count == 0)
        {
            return (null, 0m);
        }

        OrderPromotion? bestPromo = null;
        decimal bestDiscount = 0m;

        foreach (var promo in candidates)
        {
            decimal rawDiscount = string.Equals(promo.DiscountType, "PERCENTAGE", StringComparison.OrdinalIgnoreCase)
                ? subtotal * (promo.DiscountValue / 100m)
                : promo.DiscountValue;

            if (string.Equals(promo.DiscountType, "PERCENTAGE", StringComparison.OrdinalIgnoreCase) &&
                promo.MaxDiscountAmount.HasValue &&
                rawDiscount > promo.MaxDiscountAmount.Value)
            {
                rawDiscount = promo.MaxDiscountAmount.Value;
            }

            decimal discount = Math.Min(
                subtotal,
                Math.Max(0m, Math.Round(rawDiscount, 0, MidpointRounding.AwayFromZero)));

            if (discount <= 0m)
            {
                continue;
            }

            if (bestPromo == null ||
                discount > bestDiscount ||
                (discount == bestDiscount && promo.MinOrderValue > bestPromo.MinOrderValue) ||
                (discount == bestDiscount && promo.MinOrderValue == bestPromo.MinOrderValue && promo.OrderPromotionId > bestPromo.OrderPromotionId))
            {
                bestPromo = promo;
                bestDiscount = discount;
            }
        }

        return bestPromo != null ? (bestPromo, bestDiscount) : (null, 0m);
    }

    private async Task<List<(ProductVariant Variant, int Quantity)>> ResolveAdminOrderLinesAsync(
        IEnumerable<StaffOrderItemRequestDto> items)
    {
        var mergedRequests = new Dictionary<int, int>();
        foreach (var item in items)
        {
            if (item.Quantity <= 0)
            {
                throw new BadRequestException("Số lượng sản phẩm phải lớn hơn 0.");
            }

            mergedRequests[item.VariantId] = mergedRequests.GetValueOrDefault(item.VariantId) + item.Quantity;
        }

        var variantIds = mergedRequests.Keys.ToList();
        var variants = await dbContext.ProductVariants
            .AsNoTracking()
            .Include(v => v.Product)
            .Include(v => v.Promotions)
                .ThenInclude(p => p.Campaign)
            .Where(v => variantIds.Contains(v.VariantId))
            .ToDictionaryAsync(v => v.VariantId);

        var lines = new List<(ProductVariant Variant, int Quantity)>(mergedRequests.Count);
        foreach (var (variantId, quantity) in mergedRequests)
        {
            if (!variants.TryGetValue(variantId, out var variant))
            {
                throw new BadRequestException($"Không tìm thấy biến thể sản phẩm (Mã {variantId}).");
            }

            if (!variant.IsActive || (variant.Product != null && !variant.Product.IsActive))
            {
                throw new BadRequestException($"Sản phẩm '{variant.Product?.ProductName ?? variant.VariantName}' hiện đang tạm ngừng kinh doanh.");
            }

            if (variant.StockQuantity < quantity)
            {
                throw new BadRequestException($"Sản phẩm '{variant.Product?.ProductName ?? variant.VariantName}' chỉ còn {variant.StockQuantity} sản phẩm khả dụng.");
            }

            lines.Add((variant, quantity));
        }

        return lines;
    }

    public async Task<OrderDetailDto> CreateOrderAsync(int userId, CreateOrderRequestDto request)
    {
        var now = DateTime.UtcNow;

        await using var transaction = await dbContext.Database.BeginTransactionAsync();

        // 1. Nạp danh sách sản phẩm cần đặt (DirectItem hoặc từ Giỏ hàng)
        var (lines, cart, selectedItems) = await ResolveCheckoutLinesAsync(
            userId,
            request.CartItemIds,
            request.DirectItem,
            trackCartForRemoval: true);

        // 2. Sắp xếp theo VariantId (ngăn chặn Deadlock khi nhiều người cùng mua) & Trừ kho nguyên tử
        var orderItems = await DeductStockAndBuildOrderItemsAsync(
            lines.Select(l => (l.Variant, l.Quantity)),
            now);


        // 3. Tính tổng tiền hàng sau Product Promotion (Subtotal) & Khuyến mãi tự động theo mức hóa đơn
        decimal subtotal = orderItems.Sum(oi => oi.TotalPrice);
        var (orderPromo, orderPromoDiscount) = await ResolveBestOrderPromotionAsync(subtotal, now);
        decimal amountAfterOrderPromo = Math.Max(0, subtotal - orderPromoDiscount);

        // 4. Xử lý Voucher áp dụng toàn bill (kiểm tra MinOrderValue trên giá trị sau 2 KM tự động)
        var (voucher, userVoucher, voucherDiscount) = !string.IsNullOrWhiteSpace(request.VoucherCode)
            ? await ApplyVoucherForOrderAsync(
                userId,
                request.VoucherCode,
                amountAfterOrderPromo,
                now,
                orderPromoDiscount > 0 ? subtotal : null)
            : (null, null, 0m);
        voucherDiscount = Math.Min(voucherDiscount, amountAfterOrderPromo);

        // 5. Tạo đơn hàng mới
        decimal totalAmount = Math.Max(0, amountAfterOrderPromo - voucherDiscount);
        string orderCode = $"ORD-{now:yyyyMMdd}-{Guid.NewGuid().ToString("N")[..6].ToUpperInvariant()}";
        bool isBankTransferPaid = request.PaymentMethod == PaymentMethod.BANK_TRANSFER;

        var order = new Order
        {
            OrderCode = orderCode,
            UserId = userId,
            ReceiverName = request.ReceiverName.Trim(),
            ReceiverPhone = request.ReceiverPhone.Trim(),
            ShippingAddress = request.ShippingAddress.Trim(),
            Notes = request.Notes?.Trim(),
            OrderStatus = OrderStatus.PENDING,
            PaymentMethod = request.PaymentMethod,
            PaymentStatus = isBankTransferPaid ? PaymentStatus.PAID : PaymentStatus.PENDING,
            PaidAt = isBankTransferPaid ? now : null,
            SubtotalAmount = subtotal,
            OrderPromotionId = orderPromo?.OrderPromotionId,
            OrderPromotionName = orderPromo?.Name,
            OrderPromotionDiscountAmount = orderPromoDiscount,
            VoucherId = voucher?.VoucherId,
            VoucherCode = voucher?.Code,
            VoucherTitle = voucher?.Title,
            VoucherDiscountAmount = voucherDiscount,
            TotalAmount = totalAmount,
            CreatedAt = now,
            UpdatedAt = now,
            Items = orderItems
        };

        dbContext.Orders.Add(order);
        await dbContext.SaveChangesAsync();

        // 5 Chỉ tự động tạo Hóa đơn (Invoice) khi đơn hàng đã thanh toán (PAID)
        if (order.PaymentStatus == PaymentStatus.PAID)
        {
            await invoiceService.CreateInvoiceForOrderAsync(order, now);
        }

        // Gắn order_id vào user_voucher sau khi đã sinh order.OrderId
        if (userVoucher != null)
        {
            userVoucher.OrderId = order.OrderId;
        }

        // 6. Xóa các món đã mua khỏi giỏ hàng (bỏ qua nếu mua ngay trực tiếp)
        if (cart != null && selectedItems.Count > 0)
        {
            foreach (var item in selectedItems)
            {
                cart.Items.Remove(item);
                dbContext.CartItems.Remove(item);
            }

            cart.UpdatedAt = now;
            await dbContext.SaveChangesAsync();
        }

        // Lưu Invoice (đã Add qua InvoiceService), userVoucher.OrderId và cập nhật giỏ hàng (nếu có)
        await dbContext.SaveChangesAsync();

        await transaction.CommitAsync();

        InvalidateOrderCaches(order);

        return (await GetOrderByIdAsync(order.OrderId))!;
    }

    public async Task<OrderDetailDto> CreateOrderByStaffAsync(int staffUserId, StaffCreateOrderRequestDto request)
    {
        if (request.PaymentMethod != PaymentMethod.COD && request.PaymentMethod != PaymentMethod.BANK_TRANSFER)
        {
            throw new BadRequestException("Phương thức thanh toán không hợp lệ. Chỉ hỗ trợ COD hoặc BANK_TRANSFER.");
        }

        if (request.Items == null || request.Items.Count == 0)
        {
            throw new BadRequestException("Đơn hàng phải có ít nhất một sản phẩm.");
        }

        if (request.CustomerUserId.HasValue)
        {
            var customerExists = await dbContext.Users
                .AsNoTracking()
                .AnyAsync(u => u.UserId == request.CustomerUserId.Value);

            if (!customerExists)
            {
                throw new BadRequestException($"Không tìm thấy tài khoản khách hàng (ID = {request.CustomerUserId.Value}).");
            }
        }
        else if (!string.IsNullOrWhiteSpace(request.VoucherCode))
        {
            throw new BadRequestException("Khách vãng lai (chưa chọn tài khoản) không thể áp dụng mã giảm giá.");
        }

        var lines = await ResolveAdminOrderLinesAsync(request.Items);

        var now = DateTime.UtcNow;
        await using var transaction = await dbContext.Database.BeginTransactionAsync();

        var orderItems = await DeductStockAndBuildOrderItemsAsync(lines, now);
        decimal subtotal = orderItems.Sum(oi => oi.TotalPrice);
        var (orderPromo, orderPromoDiscount) = await ResolveBestOrderPromotionAsync(subtotal, now);
        decimal amountAfterOrderPromo = Math.Max(0, subtotal - orderPromoDiscount);

        var (voucher, userVoucher, voucherDiscount) = request.CustomerUserId.HasValue && !string.IsNullOrWhiteSpace(request.VoucherCode)
            ? await ApplyVoucherForOrderAsync(
                request.CustomerUserId.Value,
                request.VoucherCode,
                amountAfterOrderPromo,
                now,
                orderPromoDiscount > 0 ? subtotal : null)
            : (null, null, 0m);
        voucherDiscount = Math.Min(voucherDiscount, amountAfterOrderPromo);

        decimal totalAmount = Math.Max(0, amountAfterOrderPromo - voucherDiscount);
        string orderCode = $"ORD-{now:yyyyMMdd}-{Guid.NewGuid().ToString("N")[..6].ToUpperInvariant()}";
        bool isBankTransferPaid = request.PaymentMethod == PaymentMethod.BANK_TRANSFER;

        var order = new Order
        {
            OrderCode = orderCode,
            UserId = request.CustomerUserId,
            AssignedStaffId = staffUserId,
            ReceiverName = request.ReceiverName.Trim(),
            ReceiverPhone = request.ReceiverPhone.Trim(),
            ShippingAddress = request.ShippingAddress.Trim(),
            Notes = string.IsNullOrWhiteSpace(request.Notes) ? null : request.Notes.Trim(),
            OrderStatus = OrderStatus.PENDING,
            PaymentMethod = request.PaymentMethod,
            PaymentStatus = isBankTransferPaid ? PaymentStatus.PAID : PaymentStatus.PENDING,
            PaidAt = isBankTransferPaid ? now : null,
            SubtotalAmount = subtotal,
            OrderPromotionId = orderPromo?.OrderPromotionId,
            OrderPromotionName = orderPromo?.Name,
            OrderPromotionDiscountAmount = orderPromoDiscount,
            VoucherId = voucher?.VoucherId,
            VoucherCode = voucher?.Code,
            VoucherTitle = voucher?.Title,
            VoucherDiscountAmount = voucherDiscount,
            TotalAmount = totalAmount,
            CreatedAt = now,
            UpdatedAt = now,
            Items = orderItems
        };

        dbContext.Orders.Add(order);
        await dbContext.SaveChangesAsync();

        if (order.PaymentStatus == PaymentStatus.PAID)
        {
            await invoiceService.CreateInvoiceForOrderAsync(order, now);
        }

        if (userVoucher != null)
        {
            userVoucher.OrderId = order.OrderId;
        }

        await dbContext.SaveChangesAsync();
        await transaction.CommitAsync();
        InvalidateOrderCaches(order);

        return (await GetOrderByIdAsync(order.OrderId, includeCostInfo: true))!;
    }

    public async Task<PagedResult<OrderBaseDto>> GetMyOrdersAsync(int userId, OrderQueryFilter? filter = null)
    {
        var query = dbContext.Orders
            .AsNoTracking()
            .Include(o => o.Items)
            .Include(o => o.UpdatedByUser)
            .Include(o => o.AssignedStaff)
            .Where(o => o.UserId == userId);

        query = ApplyOrderFilter(query, filter);
        return await query.ToPagedResultAsync(filter ?? new OrderQueryFilter(), o => o.ToOrderBaseDto(includeCostInfo: false));
    }

    public async Task<PagedResult<OrderBaseDto>> GetAllOrdersAsync(OrderQueryFilter? filter = null)
    {
        var query = dbContext.Orders
            .AsNoTracking()
            .Include(o => o.Items)
                .ThenInclude(i => i.Variant)
                    .ThenInclude(v => v!.Product)
                        .ThenInclude(p => p!.Category)
            .Include(o => o.UpdatedByUser)
            .Include(o => o.AssignedStaff)
            .AsQueryable();

        query = ApplyOrderFilter(query, filter);
        return await query.ToPagedResultAsync(filter ?? new OrderQueryFilter(), o => o.ToOrderBaseDto(includeCostInfo: true));
    }

    public async Task<Dictionary<string, int>> GetOrderStatusCountsAsync()
    {
        var statusCounts = await dbContext.Orders
            .AsNoTracking()
            .GroupBy(o => o.OrderStatus)
            .Select(g => new { Status = g.Key, Count = g.Count() })
            .ToListAsync();

        var result = new Dictionary<string, int>(StringComparer.OrdinalIgnoreCase)
        {
            ["ALL"] = 0,
            ["PENDING"] = 0,
            ["CONFIRMED"] = 0,
            ["SHIPPING"] = 0,
            ["DELIVERED"] = 0,
            ["CANCELLED"] = 0,
            ["RETURNED"] = 0
        };

        int total = 0;
        foreach (var sc in statusCounts)
        {
            var key = sc.Status.ToString();
            result[key] = sc.Count;
            total += sc.Count;
        }
        result["ALL"] = total;

        return result;
    }

    public async Task<OrderDetailDto?> GetOrderByIdAsync(int orderId, int? userId = null, bool includeCostInfo = false)
    {
        var query = BuildOrderDetailQuery().Where(o => o.OrderId == orderId);
        if (userId.HasValue)
        {
            query = query.Where(o => o.UserId == userId.Value);
        }

        var order = await query.FirstOrDefaultAsync();
        return order?.ToOrderDetailDto(includeCostInfo);
    }

    public async Task<OrderDetailDto?> GetOrderByCodeAsync(string orderCode, int? userId = null, bool includeCostInfo = false)
    {
        var cleanCode = orderCode.Trim();
        var query = BuildOrderDetailQuery().Where(o => o.OrderCode == cleanCode);
        if (userId.HasValue)
        {
            query = query.Where(o => o.UserId == userId.Value);
        }

        var order = await query.FirstOrDefaultAsync();
        return order?.ToOrderDetailDto(includeCostInfo);
    }

    public async Task<OrderDetailDto> CancelOrderAsync(int orderId, int? userId, CancelOrderRequestDto request, bool isAdmin = false)
    {
        await using var transaction = await dbContext.Database.BeginTransactionAsync();

        var order = await dbContext.Orders
            .Include(o => o.Items)
                .ThenInclude(i => i.Variant)
            .Include(o => o.Voucher)
            .FirstOrDefaultAsync(o => o.OrderId == orderId)
            ?? throw new NotFoundException($"Không tìm thấy đơn hàng có mã ID = {orderId}.");

        if (!isAdmin && userId.HasValue && order.UserId != userId.Value)
        {
            throw new ForbiddenException("Bạn không có quyền thực hiện thao tác hủy đơn hàng này.");
        }

        if (order.OrderStatus == OrderStatus.CANCELLED)
        {
            throw new BadRequestException("Đơn hàng này đã bị hủy trước đó.");
        }

        if (order.OrderStatus == OrderStatus.RETURNED)
        {
            throw new BadRequestException("Đơn hàng này đã được xử lý hoàn về kho trước đó.");
        }

        if (order.OrderStatus != OrderStatus.PENDING && order.OrderStatus != OrderStatus.CONFIRMED && order.OrderStatus != OrderStatus.SHIPPING)
        {
            throw new BadRequestException($"Không thể hủy đơn hàng đang ở trạng thái {order.OrderStatus}. Chỉ cho phép hủy khi đơn ở trạng thái Chờ xử lý, Đã xác nhận hoặc Đang vận chuyển.");
        }

        var now = DateTime.UtcNow;

        // 1. Hoàn trả tồn kho nguyên tử cho từng biến thể
        foreach (var item in order.Items)
        {
            await dbContext.ProductVariants
                .Where(v => v.VariantId == item.VariantId)
                .ExecuteUpdateAsync(s => s.SetProperty(v => v.StockQuantity, v => v.StockQuantity + item.Quantity));
        }

        // 2. Hoàn trả Voucher vào ví nếu có
        if (order.VoucherId.HasValue)
        {
            var userVoucher = await dbContext.UserVouchers
                .FirstOrDefaultAsync(uv => uv.OrderId == order.OrderId);

            if (userVoucher != null)
            {
                userVoucher.IsUsed = false;
                userVoucher.UsedAt = null;
                userVoucher.OrderId = null;
            }

            await dbContext.Vouchers
                .Where(v => v.VoucherId == order.VoucherId.Value && v.UsedCount > 0)
                .ExecuteUpdateAsync(s => s.SetProperty(v => v.UsedCount, v => v.UsedCount - 1));
        }

        // 3. Cập nhật trạng thái hủy
        order.OrderStatus = OrderStatus.CANCELLED;
        order.CancelledAt = now;
        order.CancellationReason = request.Reason.Trim();
        order.UpdatedAt = now;
        if (userId.HasValue)
        {
            order.UpdatedByUserId = userId.Value;
        }

        if (order.PaymentStatus == PaymentStatus.PAID)
        {
            order.PaymentStatus = PaymentStatus.REFUNDED;
        }

        // 4. Đồng bộ trạng thái Hóa đơn sang CANCELLED qua InvoiceService
        await invoiceService.SyncInvoiceStatusWithOrderAsync(order, now);

        await dbContext.SaveChangesAsync();
        await transaction.CommitAsync();
        InvalidateOrderCaches(order);

        return (await GetOrderByIdAsync(order.OrderId, includeCostInfo: isAdmin))!;
    }

    public async Task<OrderDetailDto> ReturnOrderAsync(int orderId, int? userId, string reason)
    {
        await using var transaction = await dbContext.Database.BeginTransactionAsync();

        var order = await dbContext.Orders
            .Include(o => o.Items)
                .ThenInclude(i => i.Variant)
            .Include(o => o.Voucher)
            .FirstOrDefaultAsync(o => o.OrderId == orderId)
            ?? throw new NotFoundException($"Không tìm thấy đơn hàng có mã ID = {orderId}.");

        if (order.OrderStatus == OrderStatus.RETURNED)
        {
            throw new BadRequestException("Đơn hàng này đã được xác nhận hoàn về kho trước đó.");
        }

        if (order.OrderStatus == OrderStatus.CANCELLED)
        {
            throw new BadRequestException("Đơn hàng này đã bị hủy trước đó.");
        }

        var now = DateTime.UtcNow;

        // 1. Hoàn trả tồn kho nguyên tử cho từng sản phẩm
        foreach (var item in order.Items)
        {
            await dbContext.ProductVariants
                .Where(v => v.VariantId == item.VariantId)
                .ExecuteUpdateAsync(s => s.SetProperty(v => v.StockQuantity, v => v.StockQuantity + item.Quantity));
        }

        // 2. Hoàn trả Voucher vào ví nếu có
        if (order.VoucherId.HasValue)
        {
            var userVoucher = await dbContext.UserVouchers
                .FirstOrDefaultAsync(uv => uv.OrderId == order.OrderId);

            if (userVoucher != null)
            {
                userVoucher.IsUsed = false;
                userVoucher.UsedAt = null;
                userVoucher.OrderId = null;
            }

            await dbContext.Vouchers
                .Where(v => v.VoucherId == order.VoucherId.Value && v.UsedCount > 0)
                .ExecuteUpdateAsync(s => s.SetProperty(v => v.UsedCount, v => v.UsedCount - 1));
        }

        // 3. Cập nhật trạng thái hoàn hàng
        order.OrderStatus = OrderStatus.RETURNED;
        order.CancelledAt = now;
        order.CancellationReason = reason.Trim();
        order.UpdatedAt = now;
        if (userId.HasValue)
        {
            order.UpdatedByUserId = userId.Value;
        }

        if (order.PaymentStatus == PaymentStatus.PAID)
        {
            order.PaymentStatus = PaymentStatus.REFUNDED;
        }

        await invoiceService.SyncInvoiceStatusWithOrderAsync(order, now);

        await dbContext.SaveChangesAsync();
        await transaction.CommitAsync();
        InvalidateOrderCaches(order);

        return (await GetOrderByIdAsync(order.OrderId, includeCostInfo: true))!;
    }

    public async Task<OrderDetailDto> UpdateOrderStatusAsync(int orderId, UpdateOrderStatusDto request, int? updatedByUserId = null)
    {
        var order = await dbContext.Orders
            .Include(o => o.Items)
                .ThenInclude(i => i.Variant)
            .Include(o => o.Voucher)
            .FirstOrDefaultAsync(o => o.OrderId == orderId)
            ?? throw new NotFoundException($"Không tìm thấy đơn hàng có mã ID = {orderId}.");

        if (order.OrderStatus == OrderStatus.CANCELLED)
        {
            throw new BadRequestException("Không thể cập nhật trạng thái cho đơn hàng đã bị hủy.");
        }

        if (order.OrderStatus == OrderStatus.RETURNED)
        {
            throw new BadRequestException("Không thể cập nhật trạng thái cho đơn hàng đã hoàn về kho.");
        }

        // Nếu chuyển sang CANCELLED, gọi qua nghiệp vụ CancelOrderAsync để hoàn kho và voucher
        if (request.Status == OrderStatus.CANCELLED)
        {
            return await CancelOrderAsync(orderId, updatedByUserId, new CancelOrderRequestDto
            {
                Reason = request.Reason ?? "Quản trị viên / Nhân viên bán hàng hủy đơn hàng"
            }, isAdmin: true);
        }

        // Nếu chuyển sang RETURNED, gọi qua ReturnOrderAsync để hoàn kho và voucher
        if (request.Status == OrderStatus.RETURNED)
        {
            return await ReturnOrderAsync(orderId, updatedByUserId, request.Reason ?? "Giao hàng thất bại / Khách từ chối nhận hàng (Hoàn hàng về kho)");
        }

        var now = DateTime.UtcNow;
        order.OrderStatus = request.Status;
        order.UpdatedAt = now;
        if (updatedByUserId.HasValue)
        {
            order.UpdatedByUserId = updatedByUserId.Value;

            // Write-Once Sales Ownership: gắn cố định cho nhân viên đầu tiên duyệt/xử lý đơn
            // (chỉ áp dụng cho nhân viên bán hàng SALES_STAFF và Admin; không ghi đè khi đã có người phụ trách)
            if (!order.AssignedStaffId.HasValue)
            {
                var isSalesOrAdmin = await dbContext.Users
                    .AsNoTracking()
                    .AnyAsync(u => u.UserId == updatedByUserId.Value
                                && (u.Admin != null
                                    || (u.Employee != null
                                        && u.UserRoles.Any(ur => ur.RoleId == UserRoleTypeExtensions.SalesStaff))));

                if (isSalesOrAdmin)
                {
                    order.AssignedStaffId = updatedByUserId.Value;
                }
            }
        }

        // Tách trạng thái đối soát thanh toán COD độc lập với giao hàng:
        // - Nếu là phương thức thanh toán chuyển khoản (BANK_TRANSFER): Đánh dấu đã thanh toán khi giao thành công (nếu chưa PAID)
        // - Nếu là COD: Giữ nguyên PaymentStatus (PENDING - Chờ đối soát tiền mặt từ bên giao vận)
        if (request.Status == OrderStatus.DELIVERED)
        {
            if (order.PaymentMethod != PaymentMethod.COD)
            {
                order.PaymentStatus = PaymentStatus.PAID;
                if (!order.PaidAt.HasValue)
                {
                    order.PaidAt = now;
                }
            }
        }

        // Đồng bộ trạng thái Hóa đơn liên kết qua InvoiceService
        await invoiceService.SyncInvoiceStatusWithOrderAsync(order, now);

        await dbContext.SaveChangesAsync();
        return (await GetOrderByIdAsync(order.OrderId, includeCostInfo: true))!;
    }

    public async Task<OrderDetailDto> UpdateOrderPaymentStatusAsync(int orderId, UpdateOrderPaymentStatusDto request, int? updatedByUserId = null)
    {
        await using var transaction = await dbContext.Database.BeginTransactionAsync();

        var order = await dbContext.Orders
            .FirstOrDefaultAsync(o => o.OrderId == orderId)
            ?? throw new NotFoundException($"Không tìm thấy đơn hàng ID = {orderId}.");

        var now = DateTime.UtcNow;

        if (request.PaymentStatus == PaymentStatus.PAID)
        {
            if (order.OrderStatus == OrderStatus.CANCELLED || order.OrderStatus == OrderStatus.RETURNED)
            {
                throw new BadRequestException("Không thể xác nhận thanh toán cho đơn hàng đã hủy hoặc đã hoàn trả.");
            }

            // Idempotent: nếu đã PAID trước đó, đảm bảo tồn tại duy nhất 1 hóa đơn PAID và giữ nguyên PaidAt cũ
            if (order.PaymentStatus == PaymentStatus.PAID)
            {
                order.PaidAt ??= now;
                await invoiceService.CreateInvoiceForOrderAsync(order, order.PaidAt.Value);
                await dbContext.SaveChangesAsync();
                await transaction.CommitAsync();
                return (await GetOrderByIdAsync(order.OrderId, includeCostInfo: true))!;
            }

            if (order.OrderStatus != OrderStatus.DELIVERED)
            {
                throw new BadRequestException("Chỉ có thể xác nhận thanh toán khi đơn hàng đã giao thành công (DELIVERED).");
            }

            order.PaymentStatus = PaymentStatus.PAID;
            order.PaidAt = now;
            order.UpdatedAt = now;
            if (updatedByUserId.HasValue)
            {
                order.UpdatedByUserId = updatedByUserId.Value;
            }

            await invoiceService.CreateInvoiceForOrderAsync(order, now);
            await dbContext.SaveChangesAsync();
            await transaction.CommitAsync();

            return (await GetOrderByIdAsync(order.OrderId, includeCostInfo: true))!;
        }

        order.PaymentStatus = request.PaymentStatus;
        order.UpdatedAt = now;
        if (updatedByUserId.HasValue)
        {
            order.UpdatedByUserId = updatedByUserId.Value;
        }

        await invoiceService.SyncInvoiceStatusWithOrderAsync(order, now);
        await dbContext.SaveChangesAsync();
        await transaction.CommitAsync();

        return (await GetOrderByIdAsync(order.OrderId, includeCostInfo: true))!;
    }

    public async Task<BatchOrderResultDto> BatchUpdateOrderStatusAsync(BatchUpdateOrderStatusDto request, int? updatedByUserId = null)
    {
        var result = new BatchOrderResultDto
        {
            TotalRequested = request.OrderIds.Count
        };

        foreach (var id in request.OrderIds.Distinct())
        {
            try
            {
                if (request.Status == OrderStatus.CANCELLED)
                {
                    await CancelOrderAsync(id, updatedByUserId, new CancelOrderRequestDto
                    {
                        Reason = request.Reason ?? "Hủy đơn hàng hàng loạt bởi quản trị viên"
                    }, isAdmin: true);
                }
                else if (request.Status == OrderStatus.RETURNED)
                {
                    await ReturnOrderAsync(id, updatedByUserId, request.Reason ?? "Hoàn hàng hàng loạt");
                }
                else
                {
                    await UpdateOrderStatusAsync(id, new UpdateOrderStatusDto
                    {
                        Status = request.Status,
                        Reason = request.Reason
                    }, updatedByUserId);
                }

                result.SuccessCount++;
            }
            catch (Exception ex)
            {
                result.FailedCount++;
                result.Messages.Add($"Đơn #{id}: {ex.Message}");
            }
        }

        return result;
    }

  
    private static List<CartItem> FilterSelectedCartItems(IEnumerable<CartItem> items, List<int>? selectedIds)
    {
        var enumerable = items.AsEnumerable();
        if (selectedIds != null && selectedIds.Count > 0)
        {
            enumerable = enumerable.Where(i => selectedIds.Contains(i.CartItemId));
        }
        return enumerable.ToList();
    }

    // Trừ kho nguyên tử theo thứ tự VariantId và tạo danh sách OrderItem snapshot giá khuyến mãi
    private async Task<List<OrderItem>> DeductStockAndBuildOrderItemsAsync(
        IEnumerable<(ProductVariant Variant, int Quantity)> lines,
        DateTime now)
    {
        var orderedLines = lines.OrderBy(l => l.Variant.VariantId).ToList();
        var orderItems = new List<OrderItem>(orderedLines.Count);

        foreach (var (variant, quantity) in orderedLines)
        {
            if (!variant.IsActive || (variant.Product != null && !variant.Product.IsActive))
            {
                throw new BadRequestException($"Sản phẩm '{variant.Product?.ProductName ?? variant.VariantName}' hiện đang tạm ngừng kinh doanh.");
            }

            var affectedRows = await dbContext.ProductVariants
                .Where(v => v.VariantId == variant.VariantId && v.StockQuantity >= quantity)
                .ExecuteUpdateAsync(s => s.SetProperty(v => v.StockQuantity, v => v.StockQuantity - quantity));

            if (affectedRows == 0)
            {
                throw new BadRequestException($"Sản phẩm '{variant.Product?.ProductName ?? variant.VariantName}' vừa hết hàng hoặc không đủ số lượng tồn kho để đặt.");
            }

            var (unitPrice, promoDiscount, promoId, promoName) = CalculateItemPricing(variant, now);

            orderItems.Add(new OrderItem
            {
                VariantId = variant.VariantId,
                ProductName = variant.Product?.ProductName ?? variant.VariantName,
                VariantName = variant.VariantName,
                ImageUrl = variant.GetDisplayImageUrl(),
                OriginalPrice = variant.Price,
                UnitPrice = unitPrice,
                CostPrice = variant.CostPrice,
                PromotionId = promoId,
                PromotionName = promoName,
                PromotionDiscount = promoDiscount,
                Quantity = quantity,
                TotalPrice = unitPrice * quantity
            });
        }

        return orderItems;
    }

    // Kiểm tra và áp dụng Voucher cho khách hàng có tài khoản
    private async Task<(Voucher Voucher, UserVoucher UserVoucher, decimal DiscountAmount)> ApplyVoucherForOrderAsync(
        int userId,
        string voucherCode,
        decimal subtotal,
        DateTime now,
        decimal? subtotalBeforeOrderPromo = null)
    {
        var cleanCode = voucherCode.Trim().ToUpperInvariant();
        var voucher = await dbContext.Vouchers
            .Include(v => v.Campaign)
            .FirstOrDefaultAsync(v => v.Code == cleanCode)
            ?? throw new BadRequestException($"Mã giảm giá '{cleanCode}' không tồn tại trên hệ thống.");

        ValidateVoucherForCheckout(voucher, subtotal, now, subtotalBeforeOrderPromo);

        var userUsageCount = await dbContext.UserVouchers
            .CountAsync(uv => uv.UserId == userId && uv.VoucherId == voucher.VoucherId && uv.IsUsed);

        if (userUsageCount >= voucher.LimitPerUser)
        {
            throw new BadRequestException($"Khách hàng đã sử dụng hết giới hạn {voucher.LimitPerUser} lần cho mã giảm giá này.");
        }

        decimal voucherDiscount = voucher.CalculateDiscount(subtotal);

        var userVoucher = await dbContext.UserVouchers
            .FirstOrDefaultAsync(uv => uv.UserId == userId && uv.VoucherId == voucher.VoucherId && !uv.IsUsed);

        if (userVoucher == null)
        {
            if (!voucher.IsPublic)
            {
                throw new BadRequestException("Mã giảm giá này chỉ dành riêng cho khách hàng được tặng thưởng.");
            }

            userVoucher = new UserVoucher
            {
                UserId = userId,
                VoucherId = voucher.VoucherId,
                AssignedType = VoucherAssignedType.CLAIMED,
                AssignedAt = now
            };
            dbContext.UserVouchers.Add(userVoucher);
        }

        var voucherUpdated = await dbContext.Vouchers
            .Where(v => v.VoucherId == voucher.VoucherId && (!v.UsageLimit.HasValue || v.UsedCount < v.UsageLimit.Value))
            .ExecuteUpdateAsync(s => s.SetProperty(v => v.UsedCount, v => v.UsedCount + 1));

        if (voucherUpdated == 0)
        {
            throw new BadRequestException("Mã giảm giá đã hết lượt sử dụng trên toàn hệ thống.");
        }

        userVoucher.IsUsed = true;
        userVoucher.UsedAt = now;

        return (voucher, userVoucher, voucherDiscount);
    }

    // Tính toán giá bán sau khuyến mãi (Promotion) tại thời điểm chỉ định
    private static (decimal unitPrice, decimal promoDiscount, int? promoId, string? promoName) CalculateItemPricing(ProductVariant variant, DateTime now)
    {
        var activePromo = variant.GetActivePromotion(now);
        if (activePromo == null)
        {
            return (variant.Price, 0, null, null);
        }

        var (calcPrice, disc) = MappingExtensions.CalculatePromotionalPrice(variant.Price, activePromo.DiscountType, activePromo.DiscountValue);
        return (calcPrice, disc, activePromo.ProductPromotionId, activePromo.Name);
    }


    // Kiểm tra tính hợp lệ cơ bản của Voucher khi đặt hàng
    private static void ValidateVoucherForCheckout(
        Voucher voucher,
        decimal subtotal,
        DateTime now,
        decimal? subtotalBeforeOrderPromo = null)
    {
        if (!voucher.IsActive || !voucher.Campaign.IsActive)
        {
            throw new BadRequestException("Mã giảm giá này hiện đang tạm khóa hoặc đã ngưng áp dụng.");
        }

        if (now < voucher.Campaign.StartDate)
        {
            throw new BadRequestException($"Mã giảm giá chỉ có hiệu lực từ ngày {DateTimeHelper.ToVietnamTime(voucher.Campaign.StartDate):dd/MM/yyyy HH:mm}.");
        }

        if (now > voucher.Campaign.EndDate)
        {
            throw new BadRequestException("Mã giảm giá đã hết hạn sử dụng.");
        }

        if (voucher.UsageLimit.HasValue && voucher.UsedCount >= voucher.UsageLimit.Value)
        {
            throw new BadRequestException("Mã giảm giá đã hết lượt sử dụng trên hệ thống.");
        }

        if (subtotal < voucher.MinOrderValue)
        {
            var message = subtotalBeforeOrderPromo.HasValue &&
                          subtotalBeforeOrderPromo.Value >= voucher.MinOrderValue
                ? $"Giá trị đơn sau khuyến mãi hóa đơn còn {subtotal:N0} VNĐ, chưa đạt mức tối thiểu {voucher.MinOrderValue:N0} VNĐ để áp dụng mã này."
                : $"Đơn hàng tối thiểu phải từ {voucher.MinOrderValue:N0} VNĐ để áp dụng mã này.";
            throw new BadRequestException(message);
        }
    }

    // Áp dụng bộ lọc và sắp xếp đơn hàng dùng chung cho cả Khách hàng và Quản trị viên
    private static IQueryable<Order> ApplyOrderFilter(IQueryable<Order> query, OrderQueryFilter? filter)
    {
        if (filter == null)
        {
            return query.OrderByDescending(o => o.CreatedAt);
        }

        if (filter.Status.HasValue)
        {
            query = query.Where(o => o.OrderStatus == filter.Status.Value);
        }

        if (filter.PaymentStatus.HasValue)
        {
            query = query.Where(o => o.PaymentStatus == filter.PaymentStatus.Value);
        }

        if (filter.PaymentMethod.HasValue)
        {
            query = query.Where(o => o.PaymentMethod == filter.PaymentMethod.Value);
        }

        if (filter.FromDate.HasValue)
        {
            var fromUtc = DateTimeHelper.NormalizeFilterFromUtc(filter.FromDate.Value);
            query = query.Where(o => o.CreatedAt >= fromUtc);
        }

        if (filter.ToDate.HasValue)
        {
            var toUtc = DateTimeHelper.NormalizeFilterToUtc(filter.ToDate.Value);
            query = query.Where(o => o.CreatedAt <= toUtc);
        }

        if (filter.MinAmount.HasValue)
        {
            query = query.Where(o => o.TotalAmount >= filter.MinAmount.Value);
        }

        if (filter.MaxAmount.HasValue)
        {
            query = query.Where(o => o.TotalAmount <= filter.MaxAmount.Value);
        }

        if (!string.IsNullOrWhiteSpace(filter.Search))
        {
            var search = filter.Search.Trim().ToLower();
            query = query.Where(o => o.OrderCode.ToLower().Contains(search) ||
                                     o.ReceiverPhone.Contains(search) ||
                                     o.ReceiverName.ToLower().Contains(search));
        }

        return filter.SortBy?.ToLower() switch
        {
            "ordercode" => filter.IsAscending ? query.OrderBy(o => o.OrderCode) : query.OrderByDescending(o => o.OrderCode),
            "totalamount" => filter.IsAscending ? query.OrderBy(o => o.TotalAmount) : query.OrderByDescending(o => o.TotalAmount),
            "orderstatus" => filter.IsAscending ? query.OrderBy(o => o.OrderStatus) : query.OrderByDescending(o => o.OrderStatus),
            _ => filter.IsAscending ? query.OrderBy(o => o.CreatedAt) : query.OrderByDescending(o => o.CreatedAt)
        };
    }

    private async Task<(
        List<(ProductVariant Variant, int Quantity, int? CartItemId)> Lines,
        Cart? Cart,
        List<CartItem> SelectedCartItems)> ResolveCheckoutLinesAsync(
        int userId,
        List<int>? cartItemIds,
        DirectCheckoutItemDto? directItem,
        bool trackCartForRemoval)
    {
        if (directItem != null)
        {
            if (directItem.Quantity <= 0)
            {
                throw new BadRequestException("Số lượng sản phẩm mua ngay phải lớn hơn 0.");
            }

            var variant = await dbContext.ProductVariants
                .AsNoTracking()
                .Include(v => v.Product)
                .Include(v => v.Promotions)
                .ThenInclude(p => p.Campaign)
                .FirstOrDefaultAsync(v => v.VariantId == directItem.VariantId)
                ?? throw new BadRequestException($"Không tìm thấy thông tin biến thể sản phẩm (Mã {directItem.VariantId}).");

            if (!variant.IsActive || (variant.Product != null && !variant.Product.IsActive))
            {
                throw new BadRequestException($"Sản phẩm '{variant.Product?.ProductName ?? variant.VariantName}' hiện đang tạm ngừng kinh doanh.");
            }

            if (variant.StockQuantity < directItem.Quantity)
            {
                throw new BadRequestException($"Sản phẩm '{variant.Product?.ProductName ?? variant.VariantName}' chỉ còn {variant.StockQuantity} sản phẩm khả dụng.");
            }

            return (
                new List<(ProductVariant, int, int?)> { (variant, directItem.Quantity, null) },
                null,
                new List<CartItem>());
        }

        IQueryable<Cart> cartQuery = dbContext.Carts
            .Include(c => c.Items)
                .ThenInclude(i => i.Variant)
                    .ThenInclude(v => v!.Product)
            .Include(c => c.Items)
                .ThenInclude(i => i.Variant)
                    .ThenInclude(v => v!.Promotions)
                        .ThenInclude(p => p.Campaign);

        if (!trackCartForRemoval)
        {
            cartQuery = cartQuery.AsNoTracking();
        }

        var cart = await cartQuery.FirstOrDefaultAsync(c => c.UserId == userId)
            ?? throw new NotFoundException("Không tìm thấy giỏ hàng của người dùng.");

        var selectedItems = FilterSelectedCartItems(cart.Items, cartItemIds);
        if (selectedItems.Count == 0)
        {
            throw new BadRequestException("Giỏ hàng của bạn đang trống hoặc không có sản phẩm nào được chọn.");
        }

        var lines = new List<(ProductVariant, int, int?)>(selectedItems.Count);
        foreach (var item in selectedItems)
        {
            var variant = item.Variant
                ?? throw new BadRequestException($"Không tìm thấy thông tin biến thể sản phẩm (Mã {item.VariantId}).");
            lines.Add((variant, item.Quantity, item.CartItemId));
        }

        return (lines, cart, selectedItems);
    }

    /// Truy vấn cơ bản chi tiết đơn hàng (kèm User, UpdatedByUser và Items)
    private IQueryable<Order> BuildOrderDetailQuery() =>
        dbContext.Orders
            .AsNoTracking()
            .Include(o => o.User)
            .Include(o => o.UpdatedByUser)
            .Include(o => o.AssignedStaff)
            .Include(o => o.Items)
                .ThenInclude(i => i.Variant)
                    .ThenInclude(v => v!.Product)
                        .ThenInclude(p => p!.Category)
            .Include(o => o.Invoice);

    private void InvalidateOrderCaches(Order order)
    {
        cache.RemoveByPrefix(CacheKeys.Products.Prefix);
        cache.RemoveByPrefix(CacheKeys.Promotions.Prefix);
        if (order.VoucherId.HasValue)
        {
            cache.RemoveByPrefix(CacheKeys.Vouchers.Prefix);
        }
    }
}
