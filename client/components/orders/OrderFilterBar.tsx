"use client";

import { cn } from "@/lib/utils";
import { ArrowRightIcon, CalendarIcon } from "@/components/ui/icons";
import CustomSelect, { type CustomSelectOption } from "@/components/ui/CustomSelect";

const ORDER_SORT_OPTIONS: CustomSelectOption[] = [
  { value: "created_desc", label: "Thời gian: Gần nhất (Mới nhất)" },
  { value: "created_asc", label: "Thời gian: Cũ nhất trước" },
  { value: "price_desc", label: "Giá: Cao nhất đến thấp nhất" },
  { value: "price_asc", label: "Giá: Thấp nhất đến cao nhất" },
];

const ORDER_DATE_MODE_OPTIONS: CustomSelectOption[] = [
  { value: "all", label: "Tất cả thời gian" },
  { value: "from", label: "Từ mốc ngày... đến nay" },
  { value: "exact", label: "Tại 1 ngày cụ thể" },
  { value: "range", label: "Khoảng ngày tùy chọn" },
  { value: "today", label: "Hôm nay" },
  { value: "7days", label: "7 ngày qua" },
  { value: "30days", label: "30 ngày qua" },
];

export const ORDER_TABS = [
  { key: "", label: "Tất cả" },
  { key: "PENDING", label: "Chờ xác nhận" },
  { key: "CONFIRMED", label: "Đã xác nhận" },
  { key: "SHIPPING", label: "Đang giao" },
  { key: "DELIVERED", label: "Đã giao" },
  { key: "CANCELLED", label: "Đã hủy" },
];

interface OrderFilterBarProps {
  status: string;
  search: string;
  sortBy: string;
  dateMode: string;
  exactDate: string;
  fromDate: string;
  toDate: string;
  onStatusChange: (status: string) => void;
  onSearchChange: (search: string) => void;
  onSortByChange: (sortBy: string) => void;
  onDateModeChange: (mode: string) => void;
  onExactDateChange: (date: string) => void;
  onFromDateChange: (date: string) => void;
  onToDateChange: (date: string) => void;
  onResetFilters: () => void;
}

const getTabActiveClass = (key: string) => {
  switch (key) {
    case "":
      return "bg-[#111827] text-white border-[#111827] font-semibold shadow-[0_4px_12px_rgba(17,24,39,0.15)]";
    case "PENDING":
      return "bg-[#fffbeb] text-[#b45309] border-[#fcd34d] font-semibold shadow-[0_4px_12px_rgba(245,158,11,0.15)]";
    case "CONFIRMED":
      return "bg-[#eff6ff] text-[#1d4ed8] border-[#93c5fd] font-semibold shadow-[0_4px_12px_rgba(37,99,235,0.15)]";
    case "SHIPPING":
      return "bg-[#f5f3ff] text-[#6d28d9] border-[#c4b5fd] font-semibold shadow-[0_4px_12px_rgba(124,58,237,0.15)]";
    case "DELIVERED":
      return "bg-[#ecfdf5] text-[#047857] border-[#6ee7b7] font-semibold shadow-[0_4px_12px_rgba(5,150,105,0.15)]";
    case "CANCELLED":
      return "bg-[#fff1f2] text-[#be123c] border-[#fda4af] font-semibold shadow-[0_4px_12px_rgba(225,29,72,0.15)]";
    default:
      return "bg-neutral-900 text-white font-semibold";
  }
};

export default function OrderFilterBar({
  status,
  search,
  sortBy,
  dateMode,
  exactDate,
  fromDate,
  toDate,
  onStatusChange,
  onSearchChange,
  onSortByChange,
  onDateModeChange,
  onExactDateChange,
  onFromDateChange,
  onToDateChange,
  onResetFilters,
}: OrderFilterBarProps) {
  const isFilterActive =
    sortBy !== "created_desc" ||
    dateMode !== "all" ||
    Boolean(search.trim()) ||
    Boolean(fromDate) ||
    Boolean(toDate) ||
    Boolean(exactDate);

  return (
    <>
      <div className="bg-white border border-[#ebebeb] rounded-[14px] p-1.5 mb-6 shadow-[0_2px_10px_rgba(0,0,0,0.02)] overflow-x-auto [scrollbar-width:thin]" role="tablist">
        <div className="flex gap-1.5 min-w-max">
          {ORDER_TABS.map((tab) => (
            <button
              key={tab.key}
              role="tab"
              aria-selected={status === tab.key}
              className={cn(
                "flex items-center gap-2 px-4 py-2.5 rounded-[10px] border text-[0.88rem] cursor-pointer whitespace-nowrap transition-all duration-200 ease-out",
                status === tab.key
                  ? getTabActiveClass(tab.key)
                  : "border-transparent text-neutral-600 hover:bg-neutral-100 hover:text-neutral-900 font-medium"
              )}
              onClick={() => onStatusChange(tab.key)}
            >
              {tab.label}
            </button>
          ))}
        </div>
      </div>

      <div className="bg-white border border-[#ebebeb] rounded-[14px] p-4 sm:px-5 mb-6 flex flex-col gap-3.5 shadow-[0_1px_4px_rgba(0,0,0,0.03)]">
        <div className="relative flex items-center w-full">
          <div className="absolute left-3.5 text-[#9ca3af] pointer-events-none flex items-center">
            <svg
              width="16"
              height="16"
              viewBox="0 0 24 24"
              fill="none"
              stroke="currentColor"
              strokeWidth="2"
            >
              <circle cx="11" cy="11" r="8" />
              <path d="m21 21-4.3-4.3" />
            </svg>
          </div>
          <input
            type="text"
            className="w-full h-11 pl-[42px] pr-10 border border-[#e5e7eb] rounded-xl text-[0.9rem] text-[#111827] placeholder:text-[#9ca3af] outline-none focus:outline-none focus-visible:outline-none bg-[#f9fafb] hover:border-[#cbd5e1] focus:bg-white focus:border-[#64748b] focus:ring-2 focus:ring-[#111827]/10 transition-all duration-150"
            aria-label="Tìm đơn hàng"
            placeholder="Tìm theo mã đơn (ORD-...), tên người nhận hoặc số điện thoại…"
            value={search}
            onChange={(e) => onSearchChange(e.target.value)}
          />
          {search && (
            <button
              type="button"
              className="absolute right-3 bg-transparent border-0 text-[#9ca3af] text-sm cursor-pointer p-1 flex items-center justify-center rounded-full hover:bg-[#e5e7eb] hover:text-[#1f2937] focus:outline-none focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-[#111827]/15 transition-colors duration-150"
              onClick={() => onSearchChange("")}
              title="Xóa tìm kiếm"
            >
              ✕
            </button>
          )}
        </div>

        <div className="flex flex-col sm:flex-row flex-wrap gap-2.5 items-stretch sm:items-center">
          <CustomSelect
            id="order-sort-select"
            value={sortBy}
            onChange={onSortByChange}
            ariaLabel="Hiển thị theo"
            prefix="Hiển thị theo:"
            tone="neutral"
            variant="rounded"
            className="w-full sm:w-auto"
            icon={
              <svg
                width="15"
                height="15"
                viewBox="0 0 24 24"
                fill="none"
                stroke="currentColor"
                strokeWidth="2"
                aria-hidden="true"
              >
                <path d="M3 6h18M6 12h12m-9 6h6" />
              </svg>
            }
            options={ORDER_SORT_OPTIONS}
          />

          <CustomSelect
            id="order-date-mode-select"
            value={dateMode}
            onChange={onDateModeChange}
            ariaLabel="Mốc thời gian"
            prefix="Mốc thời gian:"
            tone="neutral"
            variant="rounded"
            className="w-full sm:w-auto"
            icon={<CalendarIcon className="w-[15px] h-[15px]" />}
            options={ORDER_DATE_MODE_OPTIONS}
          />

          {isFilterActive && (
            <button
              type="button"
              className="inline-flex items-center justify-center gap-1.5 h-10 px-3.5 bg-[#f3f4f6] border border-[#e5e7eb] text-[#374151] rounded-xl text-[0.83rem] font-semibold cursor-pointer hover:bg-[#e5e7eb] hover:text-[#111827] focus:outline-none focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-[#111827]/15 transition-colors duration-150 w-full sm:w-auto sm:ml-auto"
              onClick={onResetFilters}
              title="Khôi phục về mặc định"
            >
              ↺ Đặt lại bộ lọc
            </button>
          )}
        </div>

        {dateMode === "exact" && (
          <div className="flex flex-wrap items-center gap-3 p-2.5 px-3.5 bg-[#f8fafc] border border-dashed border-[#cbd5e1] rounded-[10px]">
            <label className="flex items-center gap-2 text-[0.84rem] font-semibold text-[#334155]">
              <span>Chọn ngày cụ thể:</span>
              <input
                type="date"
                className="px-3 py-1.5 border border-[#cbd5e1] rounded-lg text-[0.84rem] text-[#0f172a] bg-white outline-none focus:outline-none focus-visible:outline-none cursor-pointer focus:border-[#64748b] focus:ring-2 focus:ring-[#111827]/10"
                value={exactDate}
                onChange={(e) => onExactDateChange(e.target.value)}
              />
            </label>
            <span className="text-[0.8rem] text-[#64748b] italic">
              (Chỉ hiển thị các đơn phát sinh trong ngày này)
            </span>
          </div>
        )}

        {dateMode === "from" && (
          <div className="flex flex-wrap items-center gap-3 p-2.5 px-3.5 bg-[#f8fafc] border border-dashed border-[#cbd5e1] rounded-[10px]">
            <label className="flex items-center gap-2 text-[0.84rem] font-semibold text-[#334155]">
              <span>Từ ngày:</span>
              <input
                type="date"
                className="px-3 py-1.5 border border-[#cbd5e1] rounded-lg text-[0.84rem] text-[#0f172a] bg-white outline-none focus:outline-none focus-visible:outline-none cursor-pointer focus:border-[#64748b] focus:ring-2 focus:ring-[#111827]/10"
                value={fromDate}
                onChange={(e) => onFromDateChange(e.target.value)}
              />
            </label>
            <ArrowRightIcon className="w-4 h-4 text-[#94a3b8] shrink-0" />
            <span className="text-[0.82rem] font-medium text-[#059669] bg-[#ecfdf5] px-2.5 py-1 rounded-md border border-[#a7f3d0]">
              Cho đến hiện tại ({new Date().toLocaleDateString("vi-VN")})
            </span>
          </div>
        )}

        {dateMode === "range" && (
          <div className="flex flex-wrap items-center gap-3 p-2.5 px-3.5 bg-[#f8fafc] border border-dashed border-[#cbd5e1] rounded-[10px]">
            <label className="flex items-center gap-2 text-[0.84rem] font-semibold text-[#334155]">
              <span>Từ ngày:</span>
              <input
                type="date"
                className="px-3 py-1.5 border border-[#cbd5e1] rounded-lg text-[0.84rem] text-[#0f172a] bg-white outline-none focus:outline-none focus-visible:outline-none cursor-pointer focus:border-[#64748b] focus:ring-2 focus:ring-[#111827]/10"
                value={fromDate}
                onChange={(e) => onFromDateChange(e.target.value)}
              />
            </label>
            <ArrowRightIcon className="w-4 h-4 text-[#94a3b8] shrink-0" />
            <label className="flex items-center gap-2 text-[0.84rem] font-semibold text-[#334155]">
              <span>Đến ngày:</span>
              <input
                type="date"
                className="px-3 py-1.5 border border-[#cbd5e1] rounded-lg text-[0.84rem] text-[#0f172a] bg-white outline-none focus:outline-none focus-visible:outline-none cursor-pointer focus:border-[#64748b] focus:ring-2 focus:ring-[#111827]/10"
                value={toDate}
                onChange={(e) => onToDateChange(e.target.value)}
              />
            </label>
          </div>
        )}
      </div>
    </>
  );
}

