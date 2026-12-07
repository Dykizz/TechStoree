using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace WebBanHang.Api.Models;

/// <summary>
/// Thực thể Nhân viên - Lưu trữ thông tin định danh nhân viên nội bộ
/// Quan hệ 1 - 1 với User (Table-per-Type specialization)
/// </summary>
[Table("employees")]
public class Employee
{
    [Key]
    [Column("employee_id")]
    public int EmployeeId { get; set; }

    [ForeignKey(nameof(EmployeeId))]
    public User User { get; set; } = null!;

    [Required]
    [Column("employee_code")]
    [MaxLength(20)]
    public string EmployeeCode { get; set; } = string.Empty;
}
