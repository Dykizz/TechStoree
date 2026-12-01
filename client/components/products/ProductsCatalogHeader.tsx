"use client";

import Link from "next/link";

interface ProductsCatalogHeaderProps {
  search: string;
  selectedCategoryNames: string[];
  onSaleOnly: boolean;
  onClearToAll: () => void;
}

export default function ProductsCatalogHeader({
  search,
  selectedCategoryNames,
  onSaleOnly,
  onClearToAll,
}: ProductsCatalogHeaderProps) {
  const trimmedSearch = search.trim();

  let title = "Tất cả sản phẩm";
  let subtitle =
    "Thiết bị công nghệ chính hãng với giá bán và tồn kho cập nhật theo thời gian thực.";

  if (trimmedSearch.length > 0) {
    title = `Kết quả cho "${trimmedSearch}"`;
    subtitle =
      "Tự động hỗ trợ sửa lỗi chính tả, từ đồng nghĩa và kết hợp bộ lọc nâng cao.";
  } else if (selectedCategoryNames.length === 1) {
    title = selectedCategoryNames[0];
    subtitle = onSaleOnly
      ? `Các sản phẩm thuộc ${selectedCategoryNames[0]} đang có ưu đãi khuyến mãi.`
      : `Khám phá các sản phẩm nổi bật trong danh mục ${selectedCategoryNames[0]}.`;
  } else if (selectedCategoryNames.length > 1) {
    title = `${selectedCategoryNames.length} danh mục đang chọn`;
    subtitle = selectedCategoryNames.join(" • ");
  } else if (onSaleOnly) {
    title = "Sản phẩm đang khuyến mãi";
    subtitle = "Tổng hợp các thiết bị công nghệ đang có chương trình giảm giá.";
  }

  const hasContext =
    trimmedSearch.length > 0 ||
    selectedCategoryNames.length > 0 ||
    onSaleOnly;

  return (
    <header className="mb-6 pb-5 border-b border-[#ebebeb]">
      {/* BREADCRUMB */}
      <nav
        aria-label="Breadcrumb"
        className="flex items-center gap-2 text-[0.82rem] text-muted mb-2.5 flex-wrap"
      >
        <Link
          href="/"
          className="text-muted no-underline hover:text-ink transition-colors"
        >
          Trang chủ
        </Link>
        <span className="text-[#cccccc]" aria-hidden="true">
          /
        </span>
        {hasContext ? (
          <button
            type="button"
            onClick={onClearToAll}
            className="bg-transparent border-none p-0 text-[0.82rem] text-muted hover:text-brand cursor-pointer transition-colors"
          >
            Sản phẩm
          </button>
        ) : (
          <span className="text-ink font-medium">Sản phẩm</span>
        )}
        {selectedCategoryNames.length === 1 && (
          <>
            <span className="text-[#cccccc]" aria-hidden="true">
              /
            </span>
            <span className="text-ink font-medium">
              {selectedCategoryNames[0]}
            </span>
          </>
        )}
      </nav>

      {/* TIÊU ĐỀ */}
      <div className="min-w-0">
        <h1 className="text-[1.75rem] sm:text-[2rem] font-bold tracking-[-0.02em] text-ink leading-tight m-0">
          {title}
        </h1>
        <p className="mt-1.5 text-[0.9rem] text-muted leading-relaxed max-w-[680px]">
          {subtitle}
        </p>
      </div>
    </header>
  );
}
