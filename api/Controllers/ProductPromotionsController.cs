using Microsoft.AspNetCore.Mvc;
using WebBanHang.Api.Common;
using WebBanHang.Api.DTOs.Promotions;
using WebBanHang.Api.Exceptions;
using WebBanHang.Api.Services.Interfaces;

namespace WebBanHang.Api.Controllers;

[Route("api/product-promotions")]
[Tags("ProductPromotions")]
public class ProductPromotionsController(IProductPromotionService promotionService) : BaseApiController
{
    [HttpGet]
    [ProducesResponseType(typeof(ApiResponse<IEnumerable<ProductPromotionBaseDto>>), StatusCodes.Status200OK)]
    public async Task<IActionResult> GetAll([FromQuery] PromotionQueryFilter filter)
    {
        var result = await promotionService.GetAllAsync(filter);
        return Success(result, "Lấy danh sách khuyến mãi sản phẩm thành công.");
    }

    [HttpGet("admin")]
    [HasPermission(AppPermissions.Promotions.View)]
    [ProducesResponseType(typeof(ApiResponse<IEnumerable<ProductPromotionBaseDto>>), StatusCodes.Status200OK)]
    public async Task<IActionResult> GetAdmin([FromQuery] PromotionQueryFilter filter)
    {
        var result = await promotionService.GetAllAsync(filter);
        return Success(result, "Lấy danh sách khuyến mãi sản phẩm quản trị thành công.");
    }

    [HttpGet("{id:int}")]
    [ProducesResponseType(typeof(ApiResponse<ProductPromotionDetailDto>), StatusCodes.Status200OK)]
    public async Task<IActionResult> GetById([FromRoute] int id)
    {
        var result = await promotionService.GetByIdAsync(id)
            ?? throw new NotFoundException($"Không tìm thấy khuyến mãi sản phẩm có mã ID = {id}.");
        return Success(result, "Lấy chi tiết khuyến mãi sản phẩm thành công.");
    }

    [HttpPost]
    [HasPermission(AppPermissions.Promotions.Create)]
    [ProducesResponseType(typeof(ApiResponse<ProductPromotionDetailDto>), StatusCodes.Status201Created)]
    public async Task<IActionResult> Create([FromBody] ProductPromotionUpsertRequestDto dto)
    {
        var result = await promotionService.CreateAsync(dto);
        return CreatedSuccess(result, "Tạo khuyến mãi sản phẩm thành công.");
    }

    [HttpPut("{id:int}")]
    [HasPermission(AppPermissions.Promotions.Update)]
    [ProducesResponseType(typeof(ApiResponse<ProductPromotionDetailDto>), StatusCodes.Status200OK)]
    public async Task<IActionResult> Update([FromRoute] int id, [FromBody] ProductPromotionUpsertRequestDto dto)
    {
        var result = await promotionService.UpdateAsync(id, dto)
            ?? throw new NotFoundException($"Không tìm thấy khuyến mãi sản phẩm có mã ID = {id}.");
        return Success(result, "Cập nhật khuyến mãi sản phẩm thành công.");
    }

    [HttpDelete("{id:int}")]
    [HasPermission(AppPermissions.Promotions.Delete)]
    [ProducesResponseType(typeof(ApiResponse<object?>), StatusCodes.Status200OK)]
    public async Task<IActionResult> Delete([FromRoute] int id)
    {
        var deleted = await promotionService.DeleteAsync(id);
        if (!deleted)
        {
            throw new NotFoundException($"Không tìm thấy khuyến mãi sản phẩm có mã ID = {id}.");
        }
        return Success<object?>(null, "Xóa khuyến mãi sản phẩm thành công.");
    }

    [HttpPatch("{id:int}/toggle-active")]
    [HasPermission(AppPermissions.Promotions.Update)]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status200OK)]
    public async Task<IActionResult> ToggleActive([FromRoute] int id)
    {
        var activeState = await promotionService.ToggleActiveAsync(id)
            ?? throw new NotFoundException($"Không tìm thấy khuyến mãi sản phẩm có mã ID = {id}.");
        var statusText = activeState ? "Kích hoạt" : "Tạm dừng";
        return Success(new { isActive = activeState }, $"{statusText} khuyến mãi sản phẩm thành công.");
    }
}
