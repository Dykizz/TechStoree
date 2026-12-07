namespace WebBanHang.Api.Services.Interfaces;

public record StatisticsExportFileResult(byte[] Bytes, string ContentType, string FileName);

public interface IStatisticsExportService
{
    Task<StatisticsExportFileResult> ExportAsync(
        int? year,
        int? compareEndYear,
        string format,
        string exportedBy);
}
