"use client";

import { useEffect, useState, type FormEvent } from "react";
import { CategoryDto, ProductBaseDto } from "@/lib/types/product";
import PricePresets, { PRESETS, type PricePreset } from "./PricePresets";
import { cn } from "@/lib/utils";

export interface ProductFilterSidebarProps {
  categories: CategoryDto[];
  catalogProducts: ProductBaseDto[];
  selectedCategories: number[];
  onToggleCategory: (categoryId: number) => void;
  onClearCategories: () => void;
  minPrice?: number;
  maxPrice?: number;
  onPriceChange: (minPrice?: number, maxPrice?: number) => void;
  onSaleOnly: boolean;
  onToggleOnSale: () => void;
  inStockOnly: boolean;
  onToggleInStock: () => void;
  onResetAll: () => void;
  activeFilterCount: number;
  canReset?: boolean;
  totalItems: number;
  isMobileOpen: boolean;
  onCloseMobile: () => void;
}

const INITIAL_CATEGORY_LIMIT = 4;

function formatNumberInput(value: string): string {
  const digits = value.replace(/\D/g, "");
  if (!digits) return "";
  const num = parseInt(digits, 10);
  return num.toLocaleString("vi-VN");
}

function parseNumberInput(value: string): number | undefined {
  const digits = value.replace(/\D/g, "");
  if (!digits) return undefined;
  const num = parseInt(digits, 10);
  return isNaN(num) ? undefined : num;
}

export default function ProductFilterSidebar({
  categories,
  catalogProducts,
  selectedCategories,
  onToggleCategory,
  onClearCategories,
  minPrice,
  maxPrice,
  onPriceChange,
  onSaleOnly,
  onToggleOnSale,
  inStockOnly,
  onToggleInStock,
  onResetAll,
  activeFilterCount,
  canReset,
  totalItems,
  isMobileOpen,
  onCloseMobile,
}: ProductFilterSidebarProps) {
  const [inputMin, setInputMin] = useState(
    minPrice !== undefined ? minPrice.toLocaleString("vi-VN") : ""
  );
  const [inputMax, setInputMax] = useState(
    maxPrice !== undefined ? maxPrice.toLocaleString("vi-VN") : ""
  );
  const [priceError, setPriceError] = useState("");
  const [showAllCategories, setShowAllCategories] = useState(false);
  const [openSections, setOpenSections] = useState({
    status: true,
    price: true,
    category: true,
  });

  // Đồng bộ input khi minPrice/maxPrice thay đổi từ bên ngoài (chip xóa hoặc reset)
  const [prevPrices, setPrevPrices] = useState({ minPrice, maxPrice });
  if (prevPrices.minPrice !== minPrice || prevPrices.maxPrice !== maxPrice) {
    setPrevPrices({ minPrice, maxPrice });
    setInputMin(minPrice !== undefined ? minPrice.toLocaleString("vi-VN") : "");
    setInputMax(maxPrice !== undefined ? maxPrice.toLocaleString("vi-VN") : "");
    setPriceError("");
  }

  // Đóng drawer bằng phím Escape & khóa cuộn nền trên mobile
  useEffect(() => {
    if (!isMobileOpen) return;
    const handleKeyDown = (e: KeyboardEvent) => {
      if (e.key === "Escape") onCloseMobile();
    };
    const prevOverflow = document.body.style.overflow;
    document.body.style.overflow = "hidden";
    window.addEventListener("keydown", handleKeyDown);
    return () => {
      document.body.style.overflow = prevOverflow;
      window.removeEventListener("keydown", handleKeyDown);
    };
  }, [isMobileOpen, onCloseMobile]);

  const hasPriceFilter = minPrice !== undefined || maxPrice !== undefined;

  const activePreset = PRESETS.find((preset) => {
    if (preset.id === "all") return !hasPriceFilter;
    if (preset.min !== undefined && preset.max !== undefined) {
      return minPrice === preset.min && maxPrice === preset.max;
    }
    if (preset.min !== undefined) {
      return minPrice === preset.min && maxPrice === undefined;
    }
    if (preset.max !== undefined) {
      return maxPrice === preset.max && minPrice === undefined;
    }
    return false;
  });

  // Tính số lượng sản phẩm theo từng nhóm từ catalogProducts (nếu đã nạp)
  const categoryCountMap = new Map<number, number>();
  let saleCount = 0;
  let inStockCount = 0;
  for (const prod of catalogProducts) {
    categoryCountMap.set(
      prod.categoryId,
      (categoryCountMap.get(prod.categoryId) ?? 0) + 1
    );
    if (prod.promotion?.hasPromotion) saleCount += 1;
    if (prod.totalStock > 0) inStockCount += 1;
  }

  const hasHiddenCheckedCategory = categories
    .slice(INITIAL_CATEGORY_LIMIT)
    .some((cat) => selectedCategories.includes(cat.categoryId));
  const isCategoriesExpanded = showAllCategories || hasHiddenCheckedCategory;
  const visibleCategories = isCategoriesExpanded
    ? categories
    : categories.slice(0, INITIAL_CATEGORY_LIMIT);
  const hiddenCategoryCount = Math.max(
    0,
    categories.length - INITIAL_CATEGORY_LIMIT
  );

  const toggleSection = (key: keyof typeof openSections) => {
    setOpenSections((prev) => ({ ...prev, [key]: !prev[key] }));
  };

  const handleSelectPreset = (preset: PricePreset) => {
    setPriceError("");
    if (preset.id === "all") {
      setInputMin("");
      setInputMax("");
      onPriceChange(undefined, undefined);
    } else {
      setInputMin(
        preset.min !== undefined ? preset.min.toLocaleString("vi-VN") : ""
      );
      setInputMax(
        preset.max !== undefined ? preset.max.toLocaleString("vi-VN") : ""
      );
      onPriceChange(preset.min, preset.max);
    }
  };

  const handleApplyCustomPrice = (e: FormEvent) => {
    e.preventDefault();
    const parsedMin = parseNumberInput(inputMin);
    const parsedMax = parseNumberInput(inputMax);

    if (
      parsedMin !== undefined &&
      parsedMax !== undefined &&
      parsedMin > parsedMax
    ) {
      setPriceError("Giá tối thiểu không được lớn hơn giá tối đa.");
      return;
    }

    if (parsedMin === undefined && parsedMax === undefined) {
      setPriceError("Vui lòng nhập ít nhất một mức giá.");
      return;
    }

    setPriceError("");
    onPriceChange(parsedMin, parsedMax);
  };

  const filterBody = (
    <div className="flex flex-col gap-3.5">
      {/* 1. LỌC NHANH: ƯU ĐÃI & TÌNH TRẠNG KHO */}
      <div className="flex flex-col gap-2">
        <button
          type="button"
          onClick={() => toggleSection("status")}
          aria-expanded={openSections.status}
          className="w-full flex items-center justify-between bg-transparent border-none p-0 cursor-pointer text-left"
        >
          <span className="text-[0.76rem] font-bold uppercase tracking-[0.06em] text-ink">
            Ưu đãi &amp; Kho hàng
          </span>
          <svg
            width="14"
            height="14"
            viewBox="0 0 24 24"
            fill="none"
            stroke="currentColor"
            strokeWidth="2.2"
            strokeLinecap="round"
            strokeLinejoin="round"
            className={cn(
              "text-muted transition-transform duration-150",
              openSections.status && "rotate-180"
            )}
            aria-hidden="true"
          >
            <path d="m6 9 6 6 6-6" />
          </svg>
        </button>

        {openSections.status && (
          <div className="flex flex-col gap-1.5">
            <label
              className={cn(
                "flex items-center justify-between gap-2 px-2.5 py-1.5 rounded-lg border text-[0.83rem] cursor-pointer transition-all select-none",
                onSaleOnly
                  ? "bg-[#fff5f5] border-[#f5c2c7] text-brand font-semibold"
                  : "bg-white border-[#e5e5e7] text-[#333333] hover:border-[#c7c7cc] font-medium"
              )}
            >
              <span className="flex items-center gap-2">
                <input
                  type="checkbox"
                  checked={onSaleOnly}
                  onChange={onToggleOnSale}
                  className="w-3.5 h-3.5 rounded accent-brand cursor-pointer shrink-0"
                />
                <span>Đang khuyến mãi</span>
              </span>
              {catalogProducts.length > 0 && (
                <span className="text-[0.73rem] text-muted tabular-nums">
                  {saleCount}
                </span>
              )}
            </label>

            <label
              className={cn(
                "flex items-center justify-between gap-2 px-2.5 py-1.5 rounded-lg border text-[0.83rem] cursor-pointer transition-all select-none",
                inStockOnly
                  ? "bg-[#fff5f5] border-[#f5c2c7] text-brand font-semibold"
                  : "bg-white border-[#e5e5e7] text-[#333333] hover:border-[#c7c7cc] font-medium"
              )}
            >
              <span className="flex items-center gap-2">
                <input
                  type="checkbox"
                  checked={inStockOnly}
                  onChange={onToggleInStock}
                  className="w-3.5 h-3.5 rounded accent-brand cursor-pointer shrink-0"
                />
                <span>Chỉ hiện còn hàng</span>
              </span>
              {catalogProducts.length > 0 && (
                <span className="text-[0.73rem] text-muted tabular-nums">
                  {inStockCount}
                </span>
              )}
            </label>
          </div>
        )}
      </div>

      <hr className="border-0 border-t border-[#efefef] m-0" />

      {/* 2. KHOẢNG GIÁ */}
      <div className="flex flex-col gap-2.5">
        <div className="flex items-center justify-between gap-2">
          <button
            type="button"
            onClick={() => toggleSection("price")}
            aria-expanded={openSections.price}
            className="flex-1 flex items-center justify-between bg-transparent border-none p-0 cursor-pointer text-left"
          >
            <span className="text-[0.76rem] font-bold uppercase tracking-[0.06em] text-ink">
              Khoảng giá
            </span>
            <svg
              width="14"
              height="14"
              viewBox="0 0 24 24"
              fill="none"
              stroke="currentColor"
              strokeWidth="2.2"
              strokeLinecap="round"
              strokeLinejoin="round"
              className={cn(
                "text-muted transition-transform duration-150",
                openSections.price && "rotate-180"
              )}
              aria-hidden="true"
            >
              <path d="m6 9 6 6 6-6" />
            </svg>
          </button>
          {hasPriceFilter && (
            <button
              type="button"
              onClick={() => onPriceChange(undefined, undefined)}
              className="bg-transparent border-none text-[0.74rem] font-semibold text-brand hover:underline cursor-pointer p-0 shrink-0"
            >
              Đặt lại
            </button>
          )}
        </div>

        {openSections.price && (
          <>
            <PricePresets
              compact
              activePresetId={activePreset?.id}
              onSelectPreset={handleSelectPreset}
            />

            <form
              onSubmit={handleApplyCustomPrice}
              className="flex flex-col gap-1.5"
            >
              <div className="grid grid-cols-[1fr_auto_1fr_auto] items-center gap-1">
                <input
                  type="text"
                  inputMode="numeric"
                  placeholder="Từ (₫)"
                  value={inputMin}
                  onChange={(e) => {
                    setInputMin(formatNumberInput(e.target.value));
                    if (priceError) setPriceError("");
                  }}
                  aria-label="Giá tối thiểu"
                  className="w-full min-w-0 px-2 py-1.5 border border-[#e0e0e0] rounded-lg text-[0.78rem] text-ink bg-white outline-none transition-colors focus:border-brand"
                />
                <span className="text-[#999999] text-[0.78rem]">–</span>
                <input
                  type="text"
                  inputMode="numeric"
                  placeholder="Đến (₫)"
                  value={inputMax}
                  onChange={(e) => {
                    setInputMax(formatNumberInput(e.target.value));
                    if (priceError) setPriceError("");
                  }}
                  aria-label="Giá tối đa"
                  className="w-full min-w-0 px-2 py-1.5 border border-[#e0e0e0] rounded-lg text-[0.78rem] text-ink bg-white outline-none transition-colors focus:border-brand"
                />
                <button
                  type="submit"
                  className="px-2.5 py-1.5 rounded-lg bg-brand text-white text-[0.76rem] font-semibold border-none cursor-pointer transition-colors hover:bg-brand-hover whitespace-nowrap"
                >
                  Lọc
                </button>
              </div>
              {priceError && (
                <p
                  className="text-[0.74rem] text-brand font-medium"
                  role="alert"
                >
                  {priceError}
                </p>
              )}
            </form>
          </>
        )}
      </div>

      <hr className="border-0 border-t border-[#efefef] m-0" />

      {/* 3. DANH MỤC SẢN PHẨM (MULTI-SELECT COMPACT) */}
      <div className="flex flex-col gap-2">
        <div className="flex items-center justify-between gap-2">
          <button
            type="button"
            onClick={() => toggleSection("category")}
            aria-expanded={openSections.category}
            className="flex-1 flex items-center justify-between bg-transparent border-none p-0 cursor-pointer text-left"
          >
            <span className="text-[0.76rem] font-bold uppercase tracking-[0.06em] text-ink">
              Danh mục
            </span>
            <svg
              width="14"
              height="14"
              viewBox="0 0 24 24"
              fill="none"
              stroke="currentColor"
              strokeWidth="2.2"
              strokeLinecap="round"
              strokeLinejoin="round"
              className={cn(
                "text-muted transition-transform duration-150",
                openSections.category && "rotate-180"
              )}
              aria-hidden="true"
            >
              <path d="m6 9 6 6 6-6" />
            </svg>
          </button>
          {selectedCategories.length > 0 && (
            <button
              type="button"
              onClick={onClearCategories}
              className="bg-transparent border-none text-[0.74rem] font-semibold text-brand hover:underline cursor-pointer p-0 shrink-0"
            >
              Bỏ chọn ({selectedCategories.length})
            </button>
          )}
        </div>

        {openSections.category && (
          <div
            className="flex flex-col gap-1"
            role="group"
            aria-label="Lọc theo danh mục"
          >
            <button
              type="button"
              onClick={onClearCategories}
              className={cn(
                "w-full flex items-center justify-between px-2.5 py-1.5 rounded-lg text-[0.83rem] text-left cursor-pointer transition-colors border",
                selectedCategories.length === 0
                  ? "bg-[#fff5f5] text-brand border-[#f5c2c7] font-semibold"
                  : "bg-white text-[#444444] border-transparent hover:bg-[#f5f5f7] hover:text-ink font-medium"
              )}
            >
              <span>Tất cả danh mục</span>
              {catalogProducts.length > 0 && (
                <span
                  className={cn(
                    "text-[0.72rem] tabular-nums",
                    selectedCategories.length === 0
                      ? "px-1.5 py-0.5 rounded-full bg-brand/10 text-brand font-semibold"
                      : "text-muted"
                  )}
                >
                  {catalogProducts.length}
                </span>
              )}
            </button>

            {visibleCategories.map((cat) => {
              const isChecked = selectedCategories.includes(cat.categoryId);
              const count = categoryCountMap.get(cat.categoryId);
              return (
                <label
                  key={cat.categoryId}
                  className={cn(
                    "flex items-center justify-between gap-2 px-2.5 py-1.5 rounded-lg text-[0.83rem] cursor-pointer transition-colors select-none border",
                    isChecked
                      ? "bg-[#fff5f5] border-[#f5c2c7] text-brand font-semibold"
                      : "bg-white border-transparent text-[#444444] hover:bg-[#f5f5f7] hover:text-ink font-medium"
                  )}
                >
                  <span className="flex items-center gap-2 min-w-0">
                    <input
                      type="checkbox"
                      checked={isChecked}
                      onChange={() => onToggleCategory(cat.categoryId)}
                      className="w-3.5 h-3.5 rounded border-[#d1d5db] accent-brand cursor-pointer shrink-0"
                    />
                    <span className="leading-snug">{cat.categoryName}</span>
                  </span>
                  {count !== undefined && (
                    <span
                      className={cn(
                        "text-[0.72rem] tabular-nums shrink-0",
                        isChecked ? "text-brand/80" : "text-muted"
                      )}
                    >
                      {count}
                    </span>
                  )}
                </label>
              );
            })}

            {hiddenCategoryCount > 0 && !hasHiddenCheckedCategory && (
              <button
                type="button"
                onClick={() => setShowAllCategories((prev) => !prev)}
                className="self-start px-2.5 py-1 bg-transparent border-none text-[0.78rem] font-semibold text-brand hover:underline cursor-pointer"
              >
                {isCategoriesExpanded
                  ? "Thu gọn"
                  : `Xem thêm ${hiddenCategoryCount} danh mục`}
              </button>
            )}
          </div>
        )}
      </div>
    </div>
  );

  const isResettable = canReset ?? activeFilterCount > 0;

  return (
    <>
      {/* DESKTOP LEFT SIDEBAR */}
      <aside
        className="hidden lg:block w-[272px] shrink-0 sticky top-[88px] self-start max-h-[calc(100vh-108px)] overflow-y-auto [scrollbar-width:thin] bg-white border border-[#ebebeb] rounded-2xl p-4 shadow-[0_2px_12px_rgba(0,0,0,0.03)]"
        aria-label="Bộ lọc sản phẩm"
      >
        <div className="flex items-center justify-between gap-2 pb-3 mb-3.5 border-b border-[#efefef]">
          <div className="flex items-center gap-2">
            <svg
              width="16"
              height="16"
              viewBox="0 0 24 24"
              fill="none"
              stroke="currentColor"
              strokeWidth="2"
              strokeLinecap="round"
              strokeLinejoin="round"
              className="text-ink shrink-0"
              aria-hidden="true"
            >
              <polygon points="22 3 2 3 10 12.46 10 19 14 21 14 12.46 22 3" />
            </svg>
            <h2 className="text-[0.95rem] font-bold text-ink">Bộ lọc</h2>
            {activeFilterCount > 0 && (
              <span className="inline-flex items-center justify-center min-w-[18px] h-[18px] px-1.5 rounded-full bg-brand text-white text-[0.7rem] font-bold tabular-nums">
                {activeFilterCount}
              </span>
            )}
          </div>

          {isResettable && (
            <button
              type="button"
              onClick={onResetAll}
              className="inline-flex items-center gap-1 px-2 py-1 rounded-md bg-[#fff5f5] border border-[#f5c2c7] text-[0.74rem] font-semibold text-brand hover:bg-[#ffecee] cursor-pointer transition-colors"
            >
              <svg
                width="12"
                height="12"
                viewBox="0 0 24 24"
                fill="none"
                stroke="currentColor"
                strokeWidth="2.2"
                strokeLinecap="round"
                strokeLinejoin="round"
                aria-hidden="true"
              >
                <path d="M3 12a9 9 0 1 0 9-9 9.75 9.75 0 0 0-6.74 2.74L3 8" />
                <path d="M3 3v5h5" />
              </svg>
              <span>Đặt lại</span>
            </button>
          )}
        </div>

        {filterBody}

        <div className="pt-3.5 mt-3.5 border-t border-[#efefef]">
          <button
            type="button"
            onClick={onResetAll}
            disabled={!isResettable}
            className={cn(
              "w-full inline-flex items-center justify-center gap-1.5 py-2 px-3 rounded-xl border text-[0.82rem] font-semibold transition-colors",
              isResettable
                ? "border-[#e5e5e7] bg-[#fafafa] text-ink hover:bg-[#fff5f5] hover:border-[#f5c2c7] hover:text-brand cursor-pointer"
                : "border-[#f0f0f2] bg-[#fafafa] text-[#b5b5ba] cursor-not-allowed"
            )}
          >
            <svg
              width="14"
              height="14"
              viewBox="0 0 24 24"
              fill="none"
              stroke="currentColor"
              strokeWidth="2"
              strokeLinecap="round"
              strokeLinejoin="round"
              aria-hidden="true"
            >
              <path d="M3 12a9 9 0 1 0 9-9 9.75 9.75 0 0 0-6.74 2.74L3 8" />
              <path d="M3 3v5h5" />
            </svg>
            <span>Đặt lại bộ lọc</span>
          </button>
        </div>
      </aside>

      {/* MOBILE / TABLET FILTER DRAWER */}
      {isMobileOpen && (
        <div
          className="fixed inset-0 z-[60] lg:hidden flex"
          role="dialog"
          aria-modal="true"
          aria-label="Bộ lọc sản phẩm"
        >
          <div
            className="fixed inset-0 bg-black/45 backdrop-blur-[2px] animate-[fadeIn_0.2s_ease-out]"
            onClick={onCloseMobile}
            aria-hidden="true"
          />

          <div className="relative z-10 w-full max-w-[340px] h-full bg-white shadow-2xl flex flex-col">
            <div className="flex items-center justify-between px-5 py-4 border-b border-[#ebebeb]">
              <div className="flex items-center gap-2">
                <h2 className="text-[1.05rem] font-bold text-ink">
                  Bộ lọc nâng cao
                </h2>
                {activeFilterCount > 0 && (
                  <span className="inline-flex items-center justify-center min-w-[20px] h-5 px-1.5 rounded-full bg-brand text-white text-[0.72rem] font-bold">
                    {activeFilterCount}
                  </span>
                )}
              </div>
              <button
                type="button"
                onClick={onCloseMobile}
                aria-label="Đóng bộ lọc"
                className="w-8 h-8 rounded-full bg-[#f5f5f7] border-none text-ink flex items-center justify-center cursor-pointer hover:bg-[#e5e5e7]"
              >
                ✕
              </button>
            </div>

            <div className="flex-1 overflow-y-auto p-5">{filterBody}</div>

            <div className="px-5 py-4 border-t border-[#ebebeb] bg-[#fbfbfb] flex items-center gap-3">
              <button
                type="button"
                onClick={onResetAll}
                disabled={!isResettable}
                className={cn(
                  "py-2.5 px-4 rounded-xl border text-[0.88rem] font-semibold transition-colors",
                  isResettable
                    ? "border-[#d4d4d8] bg-white text-ink hover:bg-[#f5f5f7] cursor-pointer"
                    : "border-[#ececef] bg-[#f8f8fa] text-[#b5b5ba] cursor-not-allowed"
                )}
              >
                Đặt lại
              </button>
              <button
                type="button"
                onClick={onCloseMobile}
                className="flex-1 py-2.5 px-4 rounded-xl border-none bg-brand text-white text-[0.9rem] font-semibold cursor-pointer hover:bg-brand-hover"
              >
                Xem {totalItems} sản phẩm
              </button>
            </div>
          </div>
        </div>
      )}
    </>
  );
}
