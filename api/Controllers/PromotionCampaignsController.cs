using Microsoft.AspNetCore.Mvc;
using WebBanHang.Api.Common;
using WebBanHang.Api.DTOs.Promotions;
using WebBanHang.Api.Enums;
using WebBanHang.Api.Exceptions;
using WebBanHang.Api.Services.Interfaces;

namespace WebBanHang.Api.Controllers;

[Route("api/promotion-campaigns")]
[Tags("PromotionCampaigns")]
public class PromotionCampaignsController(IPromotionCampaignService campaignService) : BaseApiController
{
    [HttpGet]
    [HasPermission(AppPermissions.Promotions.View)]
    [ProducesResponseType(typeof(ApiResponse<IEnumerable<PromotionCampaignBaseDto>>), StatusCodes.Status200OK)]
    public async Task<IActionResult> GetAll(
        [FromQuery] bool? isActive = null,
        [FromQuery] PromotionStatus? status = null,
        [FromQuery] string? search = null)
    {
        var result = await campaignService.GetAllAsync(isActive, status, search);
        return Success(result, "Lấy danh sách đợt khuyến mãi thành công.");
    }

    [HttpGet("{id:int}")]
    [HasPermission(AppPermissions.Promotions.View)]
    [ProducesResponseType(typeof(ApiResponse<PromotionCampaignDetailDto>), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status404NotFound)]
    public async Task<IActionResult> GetById([FromRoute] int id)
    {
        var result = await campaignService.GetByIdAsync(id)
            ?? throw new NotFoundException($"Không tìm thấy đợt khuyến mãi có mã ID = {id}.");
        return Success(result, "Lấy chi tiết đợt khuyến mãi thành công.");
    }

    [HttpPost]
    [HasPermission(AppPermissions.Promotions.Create)]
    [ProducesResponseType(typeof(ApiResponse<PromotionCampaignDetailDto>), StatusCodes.Status201Created)]
    public async Task<IActionResult> Create([FromBody] PromotionCampaignUpsertRequestDto dto)
    {
        var result = await campaignService.CreateAsync(dto);
        return CreatedSuccess(result, "Tạo đợt khuyến mãi thành công.");
    }

    [HttpPut("{id:int}")]
    [HasPermission(AppPermissions.Promotions.Update)]
    [ProducesResponseType(typeof(ApiResponse<PromotionCampaignDetailDto>), StatusCodes.Status200OK)]
    public async Task<IActionResult> Update([FromRoute] int id, [FromBody] PromotionCampaignUpsertRequestDto dto)
    {
        var result = await campaignService.UpdateAsync(id, dto)
            ?? throw new NotFoundException($"Không tìm thấy đợt khuyến mãi có mã ID = {id}.");
        return Success(result, "Cập nhật đợt khuyến mãi thành công.");
    }

    [HttpPatch("{id:int}/toggle-active")]
    [HasPermission(AppPermissions.Promotions.Update)]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status200OK)]
    public async Task<IActionResult> ToggleActive([FromRoute] int id)
    {
        var activeState = await campaignService.ToggleActiveAsync(id)
            ?? throw new NotFoundException($"Không tìm thấy đợt khuyến mãi có mã ID = {id}.");
        var statusText = activeState ? "Kích hoạt" : "Tạm dừng";
        return Success(new { isActive = activeState }, $"{statusText} đợt khuyến mãi thành công.");
    }

    [HttpDelete("{id:int}")]
    [HasPermission(AppPermissions.Promotions.Delete)]
    [ProducesResponseType(typeof(ApiResponse<object?>), StatusCodes.Status200OK)]
    public async Task<IActionResult> Delete([FromRoute] int id)
    {
        var deleted = await campaignService.DeleteAsync(id);
        if (!deleted)
        {
            throw new NotFoundException($"Không tìm thấy đợt khuyến mãi có mã ID = {id}.");
        }
        return Success<object?>(null, "Xóa đợt khuyến mãi thành công.");
    }
}
