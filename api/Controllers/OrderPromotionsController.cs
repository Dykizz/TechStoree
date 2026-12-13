using Microsoft.AspNetCore.Mvc;
using WebBanHang.Api.Common;
using WebBanHang.Api.DTOs.Promotions;
using WebBanHang.Api.Exceptions;
using WebBanHang.Api.Services.Interfaces;

namespace WebBanHang.Api.Controllers;

[Route("api/order-promotions")]
[Tags("OrderPromotions")]
public class OrderPromotionsController(IOrderPromotionService orderPromotionService) : BaseApiController
{
    [HttpGet]
    [HasPermission(AppPermissions.Promotions.View)]
    [ProducesResponseType(typeof(ApiResponse<IEnumerable<OrderPromotionDto>>), StatusCodes.Status200OK)]
    public async Task<IActionResult> GetAll([FromQuery] PromotionQueryFilter filter)
    {
        var result = await orderPromotionService.GetAllAsync(filter);
        return Success(result, "Lấy danh sách khuyến mãi hóa đơn thành công.");
    }

    [HttpGet("{id:int}")]
    [HasPermission(AppPermissions.Promotions.View)]
    [ProducesResponseType(typeof(ApiResponse<OrderPromotionDto>), StatusCodes.Status200OK)]
    public async Task<IActionResult> GetById([FromRoute] int id)
    {
        var result = await orderPromotionService.GetByIdAsync(id)
            ?? throw new NotFoundException($"Không tìm thấy khuyến mãi hóa đơn có mã ID = {id}.");
        return Success(result, "Lấy chi tiết khuyến mãi hóa đơn thành công.");
    }

    [HttpPost]
    [HasPermission(AppPermissions.Promotions.Create)]
    [ProducesResponseType(typeof(ApiResponse<OrderPromotionDto>), StatusCodes.Status201Created)]
    public async Task<IActionResult> Create([FromBody] OrderPromotionUpsertRequestDto dto)
    {
        var result = await orderPromotionService.CreateAsync(dto);
        return CreatedSuccess(result, "Tạo khuyến mãi hóa đơn thành công.");
    }

    [HttpPut("{id:int}")]
    [HasPermission(AppPermissions.Promotions.Update)]
    [ProducesResponseType(typeof(ApiResponse<OrderPromotionDto>), StatusCodes.Status200OK)]
    public async Task<IActionResult> Update([FromRoute] int id, [FromBody] OrderPromotionUpsertRequestDto dto)
    {
        var result = await orderPromotionService.UpdateAsync(id, dto)
            ?? throw new NotFoundException($"Không tìm thấy khuyến mãi hóa đơn có mã ID = {id}.");
        return Success(result, "Cập nhật khuyến mãi hóa đơn thành công.");
    }

    [HttpDelete("{id:int}")]
    [HasPermission(AppPermissions.Promotions.Delete)]
    [ProducesResponseType(typeof(ApiResponse<object?>), StatusCodes.Status200OK)]
    public async Task<IActionResult> Delete([FromRoute] int id)
    {
        var deleted = await orderPromotionService.DeleteAsync(id);
        if (!deleted)
        {
            throw new NotFoundException($"Không tìm thấy khuyến mãi hóa đơn có mã ID = {id}.");
        }
        return Success<object?>(null, "Xóa khuyến mãi hóa đơn thành công.");
    }

    [HttpPatch("{id:int}/toggle-active")]
    [HasPermission(AppPermissions.Promotions.Update)]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status200OK)]
    public async Task<IActionResult> ToggleActive([FromRoute] int id)
    {
        var activeState = await orderPromotionService.ToggleActiveAsync(id)
            ?? throw new NotFoundException($"Không tìm thấy khuyến mãi hóa đơn có mã ID = {id}.");
        var statusText = activeState ? "Kích hoạt" : "Tạm dừng";
        return Success(new { isActive = activeState }, $"{statusText} khuyến mãi hóa đơn thành công.");
    }
}
