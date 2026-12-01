"use client";

import {
  Suspense,
  useEffect,
  useMemo,
  useState,
  useCallback,
  useRef,
} from "react";
import { useSearchParams } from "next/navigation";
import ProductCard from "@/components/products/ProductCard";
import ProductFilterSidebar from "@/components/products/ProductFilterSidebar";
import ProductsCatalogHeader from "@/components/products/ProductsCatalogHeader";
import SortDropdown, { type SortOption } from "@/components/products/SortDropdown";
import SearchBar from "@/components/search/SearchBar";
import Pagination from "@/components/ui/Pagination";
import { fetchProducts, formatPrice } from "@/lib/products-client";
import { executeSearch } from "@/lib/search/search-engine";
import { ProductBaseDto } from "@/lib/types/product";
import { useCategories } from "@/hooks/queries/useCategories";
import { useProducts } from "@/hooks/queries/useProducts";

interface SearchTypoInfo {
  hasTypo: boolean;
  originalQuery: string;
  effectiveQuery: string;
}

const VALID_SORTS = new Set<string>([
  "relevance",
  "newest",
  "price-asc",
  "price-desc",
  "name-asc",
  "name-desc",
]);

function parseCategoriesFromParams(params: URLSearchParams): number[] {
  const result = new Set<number>();
  const single = Number(params.get("category"));
  if (Number.isSafeInteger(single) && single > 0) {
    result.add(single);
  }
  const multi = params.get("categories");
  if (multi) {
    for (const part of multi.split(",")) {
      const id = Number(part.trim());
      if (Number.isSafeInteger(id) && id > 0) {
        result.add(id);
      }
    }
  }
  return Array.from(result);
}

function parsePriceParam(raw: string | null): number | undefined {
  if (!raw) return undefined;
  const num = Number(raw);
  return !Number.isNaN(num) && num >= 0 ? num : undefined;
}

function parseSortParam(raw: string | null, hasSearch: boolean): SortOption {
  if (raw && VALID_SORTS.has(raw)) {
    if (raw === "relevance" && !hasSearch) return "newest";
    return raw as SortOption;
  }
  return hasSearch ? "relevance" : "newest";
}

function ProductsContent() {
  const query = useSearchParams();
  const localUrlQuery = useRef<string | null>(null);

  const initialCategories = parseCategoriesFromParams(query);
  const initialSearch = query.get("search") || "";
  const rawPage = Number(query.get("page"));
  const initialPage =
    Number.isSafeInteger(rawPage) && rawPage > 0 ? rawPage : 1;
  const initialMinPrice = parsePriceParam(query.get("minPrice"));
  const initialMaxPrice = parsePriceParam(query.get("maxPrice"));
  const initialOnSale = query.get("onSale") === "true";
  const initialInStock = query.get("inStock") === "true";
  const initialSort = parseSortParam(
    query.get("sort"),
    initialSearch.trim().length > 0
  );

  const [products, setProducts] = useState<ProductBaseDto[]>([]);
  const { data: categories = [] } = useCategories();
  const { data: catalogData } = useProducts({ pageSize: 100 });
  const catalogProducts = useMemo(
    () => catalogData?.items || [],
    [catalogData?.items]
  );

  const [selectedCategories, setSelectedCategories] =
    useState<number[]>(initialCategories);
  const [onSaleOnly, setOnSaleOnly] = useState(initialOnSale);
  const [inStockOnly, setInStockOnly] = useState(initialInStock);
  const [search, setSearch] = useState(initialSearch);
  const [sortBy, setSortBy] = useState<SortOption>(initialSort);
  const [minPrice, setMinPrice] = useState<number | undefined>(initialMinPrice);
  const [maxPrice, setMaxPrice] = useState<number | undefined>(initialMaxPrice);
  const [page, setPage] = useState(initialPage);
  const [totalPages, setTotalPages] = useState(1);
  const [totalItems, setTotalItems] = useState(0);
  const [loading, setLoading] = useState(true);
  const [searchInfo, setSearchInfo] = useState<SearchTypoInfo | null>(null);
  const [isMobileFilterOpen, setIsMobileFilterOpen] = useState(false);

  const [error, setError] = useState("");
  const [attempt, setAttempt] = useState(0);

  // Đồng bộ URL ngay lập tức khi người dùng thay đổi bộ lọc, tìm kiếm, sắp xếp hoặc số trang
  const syncUrl = useCallback(
    (overrides: {
      categories?: number[];
      onSale?: boolean;
      inStock?: boolean;
      search?: string;
      page?: number;
      minPrice?: number | undefined;
      maxPrice?: number | undefined;
      sortBy?: SortOption;
    }) => {
      if (typeof window === "undefined") return;
      const nextCategories = overrides.categories ?? selectedCategories;
      const nextOnSale = overrides.onSale ?? onSaleOnly;
      const nextInStock = overrides.inStock ?? inStockOnly;
      const nextSearch = overrides.search ?? search;
      const nextPage = overrides.page ?? 1;
      const nextMinPrice =
        "minPrice" in overrides ? overrides.minPrice : minPrice;
      const nextMaxPrice =
        "maxPrice" in overrides ? overrides.maxPrice : maxPrice;
      const nextSortBy = overrides.sortBy ?? sortBy;

      const params = new URLSearchParams();
      if (nextCategories.length === 1) {
        params.set("category", String(nextCategories[0]));
      } else if (nextCategories.length > 1) {
        params.set("categories", nextCategories.join(","));
      }
      if (nextOnSale) params.set("onSale", "true");
      if (nextInStock) params.set("inStock", "true");
      if (nextSearch && nextSearch.trim()) {
        params.set("search", nextSearch.trim());
      }
      if (nextPage && nextPage > 1) params.set("page", String(nextPage));
      if (nextMinPrice !== undefined) {
        params.set("minPrice", String(nextMinPrice));
      }
      if (nextMaxPrice !== undefined) {
        params.set("maxPrice", String(nextMaxPrice));
      }
      const defaultSort: SortOption = nextSearch.trim()
        ? "relevance"
        : "newest";
      if (nextSortBy && nextSortBy !== defaultSort) {
        params.set("sort", nextSortBy);
      }

      const qs = params.toString();
      const newUrl = qs ? `/products?${qs}` : "/products";
      localUrlQuery.current = qs;
      window.history.replaceState(null, "", newUrl);
    },
    [
      selectedCategories,
      onSaleOnly,
      inStockOnly,
      search,
      minPrice,
      maxPrice,
      sortBy,
    ]
  );

  // Đồng bộ khi URL thay đổi (Next.js navigation hoặc Browser back/forward)
  useEffect(() => {
    // Local edits already updated state; preserve the draft (including spaces).
    // External navigation and back/forward still restore the URL filters.
    const isLocalEdit = localUrlQuery.current === query.toString();
    localUrlQuery.current = null;
    if (isLocalEdit) return;

    setSelectedCategories(parseCategoriesFromParams(query));

    const s = query.get("search") || "";
    setSearch(s);

    setOnSaleOnly(query.get("onSale") === "true");
    setInStockOnly(query.get("inStock") === "true");

    const p = Number(query.get("page"));
    setPage(Number.isSafeInteger(p) && p > 0 ? p : 1);

    setMinPrice(parsePriceParam(query.get("minPrice")));
    setMaxPrice(parsePriceParam(query.get("maxPrice")));
    setSortBy(parseSortParam(query.get("sort"), s.trim().length > 0));
  }, [query]);

  // 2. Lọc và xếp hạng sản phẩm (Kết hợp Okapi BM25 + Faceted Search)
  useEffect(() => {
    let active = true;

    async function processProducts() {
      setLoading(true);
      setError("");

      const trimmedSearch = search.trim();

      // TRƯỜNG HỢP A: CÓ TỪ KHÓA TÌM KIẾM -> DÙNG SEARCH ENGINE (BM25 + TYPO + SYNONYMS)
      if (trimmedSearch.length > 0 && catalogProducts.length > 0) {
        try {
          const searchRes = executeSearch(trimmedSearch, catalogProducts);

          if (searchRes.hasTypo) {
            setSearchInfo({
              hasTypo: true,
              originalQuery: searchRes.originalQuery,
              effectiveQuery: searchRes.effectiveQuery,
            });
          } else {
            setSearchInfo(null);
          }

          // Áp dụng Faceted Search kết hợp (Danh mục, Giá, Khuyến mãi, Tồn kho)
          let filtered = searchRes.rankedProducts;

          if (selectedCategories.length > 0) {
            filtered = filtered.filter((p) =>
              selectedCategories.includes(p.categoryId)
            );
          }

          if (onSaleOnly) {
            filtered = filtered.filter((p) => p.promotion?.hasPromotion);
          }

          if (inStockOnly) {
            filtered = filtered.filter((p) => p.totalStock > 0);
          }

          if (minPrice !== undefined) {
            filtered = filtered.filter((p) => {
              const effectivePrice =
                p.promotion?.promotionalMinPrice ?? p.minPrice;
              return effectivePrice >= minPrice;
            });
          }

          if (maxPrice !== undefined) {
            filtered = filtered.filter((p) => {
              const effectivePrice =
                p.promotion?.promotionalMinPrice ?? p.minPrice;
              return effectivePrice <= maxPrice;
            });
          }

          // Sắp xếp
          if (sortBy === "price-asc") {
            filtered = [...filtered].sort((a, b) => {
              const priceA = a.promotion?.promotionalMinPrice ?? a.minPrice;
              const priceB = b.promotion?.promotionalMinPrice ?? b.minPrice;
              return priceA - priceB;
            });
          } else if (sortBy === "price-desc") {
            filtered = [...filtered].sort((a, b) => {
              const priceA = a.promotion?.promotionalMinPrice ?? a.minPrice;
              const priceB = b.promotion?.promotionalMinPrice ?? b.minPrice;
              return priceB - priceA;
            });
          } else if (sortBy === "name-asc") {
            filtered = [...filtered].sort((a, b) =>
              a.productName.localeCompare(b.productName, "vi")
            );
          } else if (sortBy === "name-desc") {
            filtered = [...filtered].sort((a, b) =>
              b.productName.localeCompare(a.productName, "vi")
            );
          } else if (sortBy === "newest") {
            filtered = [...filtered].sort(
              (a, b) =>
                new Date(b.createdAt).getTime() -
                new Date(a.createdAt).getTime()
            );
          }
          // Nếu sortBy === "relevance" thì giữ nguyên thứ tự điểm BM25

          if (active) {
            const pageSize = 9;
            const computedTotalPages =
              Math.ceil(filtered.length / pageSize) || 1;
            const pagedItems = filtered.slice(
              (page - 1) * pageSize,
              page * pageSize
            );

            setProducts(pagedItems);
            setTotalPages(computedTotalPages);
            setTotalItems(filtered.length);
            setLoading(false);
          }
        } catch {
          if (active) {
            setError("Lỗi khi xử lý tìm kiếm.");
            setLoading(false);
          }
        }
        return;
      }

      // TRƯỜNG HỢP B: KHÔNG TÌM KIẾM -> DÙNG PHÂN TRANG VÀ LỌC SERVER-SIDE
      setSearchInfo(null);
      let sortField = "createdAt";
      let isAsc = false;

      if (sortBy === "price-asc") {
        sortField = "price";
        isAsc = true;
      } else if (sortBy === "price-desc") {
        sortField = "price";
        isAsc = false;
      } else if (sortBy === "name-asc") {
        sortField = "name";
        isAsc = true;
      } else if (sortBy === "name-desc") {
        sortField = "name";
        isAsc = false;
      }

      try {
        const res = await fetchProducts({
          page,
          pageSize: 9,
          search: undefined,
          categoryId:
            selectedCategories.length === 1
              ? selectedCategories[0]
              : undefined,
          categoryIds:
            selectedCategories.length > 1 ? selectedCategories : undefined,
          minPrice,
          maxPrice,
          sortBy: sortField,
          isAscending: isAsc,
          onSale: onSaleOnly || undefined,
          inStock: inStockOnly || undefined,
        });

        if (active) {
          setProducts(res.items);
          setTotalPages(res.meta.totalPages);
          setTotalItems(res.meta.totalItems);
          setLoading(false);
        }
      } catch {
        if (active) {
          setError("Không thể tải sản phẩm từ máy chủ.");
          setLoading(false);
        }
      }
    }

    void processProducts();
    return () => {
      active = false;
    };
  }, [
    selectedCategories,
    search,
    sortBy,
    page,
    onSaleOnly,
    inStockOnly,
    minPrice,
    maxPrice,
    attempt,
    catalogProducts,
  ]);

  const handleToggleCategory = (categoryId: number) => {
    const next = selectedCategories.includes(categoryId)
      ? selectedCategories.filter((id) => id !== categoryId)
      : [...selectedCategories, categoryId];
    setSelectedCategories(next);
    setPage(1);
    syncUrl({ categories: next, page: 1 });
  };

  const handleClearCategories = () => {
    setSelectedCategories([]);
    setPage(1);
    syncUrl({ categories: [], page: 1 });
  };

  const handlePriceChange = (min?: number, max?: number) => {
    setMinPrice(min);
    setMaxPrice(max);
    setPage(1);
    syncUrl({ minPrice: min, maxPrice: max, page: 1 });
  };

  const handleToggleOnSale = () => {
    const next = !onSaleOnly;
    setOnSaleOnly(next);
    setPage(1);
    syncUrl({ onSale: next, page: 1 });
  };

  const handleToggleInStock = () => {
    const next = !inStockOnly;
    setInStockOnly(next);
    setPage(1);
    syncUrl({ inStock: next, page: 1 });
  };

  const handlePageChange = (newPage: number) => {
    setPage(newPage);
    syncUrl({ page: newPage });
    if (typeof window !== "undefined") {
      window.scrollTo({ top: 0, behavior: "smooth" });
    }
  };

  const handleResetFilters = () => {
    setSelectedCategories([]);
    setOnSaleOnly(false);
    setInStockOnly(false);
    setSearch("");
    setMinPrice(undefined);
    setMaxPrice(undefined);
    setSortBy("newest");
    setPage(1);
    syncUrl({
      categories: [],
      onSale: false,
      inStock: false,
      search: "",
      page: 1,
      minPrice: undefined,
      maxPrice: undefined,
      sortBy: "newest",
    });
  };

  const activeFilterCount =
    selectedCategories.length +
    (onSaleOnly ? 1 : 0) +
    (inStockOnly ? 1 : 0) +
    (minPrice !== undefined || maxPrice !== undefined ? 1 : 0);

  const canResetAll =
    activeFilterCount > 0 ||
    search.trim().length > 0 ||
    sortBy !== "newest";

  const categoryNameById = useMemo(() => {
    const map = new Map<number, string>();
    for (const c of categories) {
      map.set(c.categoryId, c.categoryName);
    }
    return map;
  }, [categories]);

  const selectedCategoryNames = useMemo(
    () =>
      selectedCategories
        .map((id) => categoryNameById.get(id))
        .filter((name): name is string => Boolean(name)),
    [selectedCategories, categoryNameById]
  );

  const handleSearchUpdate = (val: string) => {
    setSearch(val);
    setPage(1);
    let nextSort = sortBy;
    if (val.trim() && sortBy === "newest") {
      nextSort = "relevance";
      setSortBy("relevance");
    } else if (!val.trim() && sortBy === "relevance") {
      nextSort = "newest";
      setSortBy("newest");
    }
    syncUrl({ search: val, page: 1, sortBy: nextSort });
  };

  return (
    <main className="min-h-[calc(100vh-68px)] bg-[#fbfbfb] pt-6 px-6 pb-20 max-sm:pt-5 max-sm:px-4 max-sm:pb-[60px]">
      <div className="max-w-[1280px] mx-auto">
        <ProductsCatalogHeader
          search={search}
          selectedCategoryNames={selectedCategoryNames}
          onSaleOnly={onSaleOnly}
          onClearToAll={handleResetFilters}
        />

        <div className="flex flex-col lg:flex-row gap-6 items-start">
          {/* BỘ LỌC BÊN TRÁI (DESKTOP SIDEBAR + MOBILE DRAWER) */}
          <ProductFilterSidebar
            categories={categories}
            catalogProducts={catalogProducts}
            selectedCategories={selectedCategories}
            onToggleCategory={handleToggleCategory}
            onClearCategories={handleClearCategories}
            minPrice={minPrice}
            maxPrice={maxPrice}
            onPriceChange={handlePriceChange}
            onSaleOnly={onSaleOnly}
            onToggleOnSale={handleToggleOnSale}
            inStockOnly={inStockOnly}
            onToggleInStock={handleToggleInStock}
            onResetAll={handleResetFilters}
            activeFilterCount={activeFilterCount}
            canReset={canResetAll}
            totalItems={totalItems}
            isMobileOpen={isMobileFilterOpen}
            onCloseMobile={() => setIsMobileFilterOpen(false)}
          />

          {/* NỘI DUNG CHÍNH BÊN PHẢI */}
          <div className="flex-1 min-w-0 w-full">
            {/* THANH TÌM KIẾM + NÚT BỘ LỌC MOBILE + SẮP XẾP + CHIPS ĐANG LỌC */}
            <section
              className="bg-white border border-[#ebebeb] rounded-2xl p-4 sm:px-5 mb-6 flex flex-col gap-3.5 shadow-[0_2px_10px_rgba(0,0,0,0.02)]"
              aria-label="Tìm kiếm và sắp xếp sản phẩm"
            >
              <div className="flex items-center justify-between gap-3 flex-wrap">
                <div className="flex-1 min-w-[240px]">
                  <SearchBar
                    value={search}
                    onChange={handleSearchUpdate}
                    onSearch={handleSearchUpdate}
                    allProducts={catalogProducts}
                  />
                </div>

                <div className="flex items-center gap-2.5 flex-wrap max-sm:w-full max-sm:justify-between">
                  <button
                    type="button"
                    onClick={() => setIsMobileFilterOpen(true)}
                    className="lg:hidden inline-flex items-center gap-2 py-2 px-4 rounded-full border-[1.5px] border-slate-200 bg-white text-[0.88rem] font-semibold text-ink cursor-pointer transition-colors hover:border-slate-300 shadow-[0_2px_8px_rgba(0,0,0,0.04)]"
                  >
                    <svg
                      width="16"
                      height="16"
                      viewBox="0 0 24 24"
                      fill="none"
                      stroke="currentColor"
                      strokeWidth="2"
                      strokeLinecap="round"
                      strokeLinejoin="round"
                      aria-hidden="true"
                    >
                      <polygon points="22 3 2 3 10 12.46 10 19 14 21 14 12.46 22 3" />
                    </svg>
                    <span>Bộ lọc</span>
                    {activeFilterCount > 0 && (
                      <span className="inline-flex items-center justify-center min-w-[18px] h-[18px] px-1 rounded-full bg-brand text-white text-[0.72rem] font-bold">
                        {activeFilterCount}
                      </span>
                    )}
                  </button>

                  <SortDropdown
                    value={sortBy}
                    showRelevance={search.trim().length > 0}
                    onChange={(nextSort) => {
                      setSortBy(nextSort);
                      setPage(1);
                      syncUrl({ sortBy: nextSort, page: 1 });
                    }}
                  />

                  {canResetAll && (
                    <button
                      type="button"
                      onClick={handleResetFilters}
                      title="Đặt lại toàn bộ bộ lọc và tìm kiếm"
                      className="inline-flex items-center gap-1.5 py-2 px-3.5 rounded-full border-[1.5px] border-[#f5c2c7] bg-[#fff5f5] text-[0.84rem] font-semibold text-brand cursor-pointer transition-colors hover:bg-[#ffecee] whitespace-nowrap"
                    >
                      <svg
                        width="14"
                        height="14"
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
              </div>

              {/* TÓM TẮT KẾT QUẢ & ACTIVE FILTER CHIPS */}
              <div className="flex items-center justify-between gap-2.5 pt-2.5 border-t border-dashed border-[#ebebeb] flex-wrap">
                <span className="text-[0.84rem] text-muted font-medium">
                  {loading
                    ? "Đang cập nhật danh sách…"
                    : `Hiển thị ${totalItems} sản phẩm phù hợp`}
                </span>

                {activeFilterCount > 0 && (
                  <div className="flex items-center gap-2 flex-wrap">
                    {selectedCategories.map((catId) => (
                      <span
                        key={catId}
                        className="inline-flex items-center gap-1.5 py-1 px-2.5 bg-[#f5f5f7] border border-[#e5e5e7] text-ink rounded-full text-[0.8rem] font-medium"
                      >
                        <span>
                          {categoryNameById.get(catId) ?? `Danh mục #${catId}`}
                        </span>
                        <button
                          type="button"
                          onClick={() => handleToggleCategory(catId)}
                          className="bg-transparent border-none text-muted hover:text-brand cursor-pointer p-0 inline-flex items-center justify-center w-4 h-4 rounded-full text-[11px]"
                          aria-label={`Bỏ lọc ${categoryNameById.get(catId) ?? catId}`}
                        >
                          ✕
                        </button>
                      </span>
                    ))}

                    {onSaleOnly && (
                      <span className="inline-flex items-center gap-1.5 py-1 px-2.5 bg-[#fff5f5] border border-[#ffd0d0] text-brand rounded-full text-[0.8rem] font-semibold">
                        <span>Đang khuyến mãi</span>
                        <button
                          type="button"
                          onClick={handleToggleOnSale}
                          className="bg-transparent border-none text-brand/70 hover:text-brand cursor-pointer p-0 inline-flex items-center justify-center w-4 h-4 rounded-full text-[11px]"
                          aria-label="Bỏ lọc khuyến mãi"
                        >
                          ✕
                        </button>
                      </span>
                    )}

                    {inStockOnly && (
                      <span className="inline-flex items-center gap-1.5 py-1 px-2.5 bg-[#fff5f5] border border-[#ffd0d0] text-brand rounded-full text-[0.8rem] font-semibold">
                        <span>Còn hàng</span>
                        <button
                          type="button"
                          onClick={handleToggleInStock}
                          className="bg-transparent border-none text-brand/70 hover:text-brand cursor-pointer p-0 inline-flex items-center justify-center w-4 h-4 rounded-full text-[11px]"
                          aria-label="Bỏ lọc còn hàng"
                        >
                          ✕
                        </button>
                      </span>
                    )}

                    {(minPrice !== undefined || maxPrice !== undefined) && (
                      <span className="inline-flex items-center gap-1.5 py-1 px-2.5 bg-[#fff5f5] border border-[#ffd0d0] text-brand rounded-full text-[0.8rem] font-semibold">
                        <span>
                          {minPrice !== undefined && maxPrice !== undefined
                            ? `${formatPrice(minPrice)} — ${formatPrice(maxPrice)}`
                            : minPrice !== undefined
                              ? `Từ ${formatPrice(minPrice)}`
                              : `Đến ${formatPrice(maxPrice!)}`}
                        </span>
                        <button
                          type="button"
                          onClick={() => handlePriceChange(undefined, undefined)}
                          className="bg-transparent border-none text-brand/70 hover:text-brand cursor-pointer p-0 inline-flex items-center justify-center w-4 h-4 rounded-full text-[11px]"
                          aria-label="Xóa lọc giá"
                        >
                          ✕
                        </button>
                      </span>
                    )}

                    <button
                      type="button"
                      onClick={handleResetFilters}
                      className="bg-transparent border-none text-[0.8rem] font-semibold text-muted underline cursor-pointer px-1 hover:text-brand"
                    >
                      Xóa tất cả
                    </button>
                  </div>
                )}
              </div>
            </section>

            {/* BANNER THÔNG BÁO SỬA LỖI CHÍNH TẢ (TYPO TOLERANCE NOTICE) */}
            {searchInfo?.hasTypo && (
              <div className="flex items-center justify-between gap-3 bg-[#fefce8] border border-[#fef08a] border-l-4 border-l-[#eab308] p-3 sm:px-[18px] rounded-lg mb-6 text-[0.92rem] text-[#854d0e] shadow-[0_2px_8px_rgba(234,179,8,0.08)]">
                <div>
                  Hiển thị kết quả cho:{" "}
                  <strong className="text-[#713f12] font-bold">
                    &ldquo;{searchInfo.effectiveQuery}&rdquo;
                  </strong>
                  .
                </div>
                <button
                  type="button"
                  className="bg-transparent border-none text-[0.84rem] text-[#92400e] underline cursor-pointer py-1 px-2 transition-colors whitespace-nowrap hover:text-[#b45309]"
                  onClick={() => {
                    setSearch(searchInfo.originalQuery);
                    setSearchInfo(null);
                    setPage(1);
                    syncUrl({ search: searchInfo.originalQuery, page: 1 });
                  }}
                  title="Tìm kiếm chính xác từ khóa gốc của bạn"
                >
                  Tìm kiếm thay thế cho &ldquo;{searchInfo.originalQuery}&rdquo;
                </button>
              </div>
            )}

            {error ? (
              <div
                className="text-center py-20 px-6 bg-white border border-[#ebebeb] rounded-xl mb-10"
                role="alert"
              >
                <p className="text-[#777777] text-[0.95rem] mb-5">{error}</p>
                <button
                  className="bg-[#111111] text-white border-none py-2.5 px-5 rounded-md text-[0.9rem] cursor-pointer transition-colors hover:bg-[#333333]"
                  onClick={() => setAttempt((a) => a + 1)}
                >
                  Thử lại
                </button>
              </div>
            ) : loading ? (
              <div className="text-center py-20 text-[#666666] text-base">
                Đang tìm kiếm sản phẩm phù hợp…
              </div>
            ) : products.length === 0 ? (
              /* GIAO DIỆN CỨU CÁNH DEAD-END RESCUE KHI 0 KẾT QUẢ */
              <div className="bg-white border border-[#ebebeb] rounded-2xl p-12 sm:px-8 mb-10 text-center flex flex-col items-center shadow-[0_4px_20px_rgba(0,0,0,0.03)]">
                <div className="w-14 h-14 rounded-full bg-slate-100 text-slate-400 flex items-center justify-center mb-4" aria-hidden="true">
                  <svg width="26" height="26" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round">
                    <circle cx="11" cy="11" r="8" />
                    <path d="m21 21-4.3-4.3" />
                  </svg>
                </div>
                <h3 className="text-[1.45rem] font-bold text-slate-900 mb-2">
                  {search.trim()
                    ? `Không tìm thấy kết quả phù hợp cho "${search}"`
                    : "Không tìm thấy sản phẩm khớp bộ lọc hiện tại"}
                </h3>
                <p className="text-[0.95rem] text-slate-500 max-w-[520px] mb-5">
                  Rất tiếc, chúng tôi không tìm thấy thiết bị nào khớp với từ
                  khóa tìm kiếm hoặc bộ lọc hiện tại.
                </p>

                <div className="bg-slate-50 border border-slate-200 rounded-lg p-3.5 sm:px-5 mb-6 text-left max-w-[520px] w-full flex flex-col gap-2">
                  <div className="text-[0.86rem] text-slate-600">
                    ✓ Kiểm tra lại lỗi chính tả hoặc thử các từ khóa ngắn gọn
                    hơn (VD: &ldquo;laptop&rdquo;, &ldquo;tai nghe&rdquo;).
                  </div>
                  <div className="text-[0.86rem] text-slate-600">
                    ✓ Thử tìm bằng từ đồng nghĩa hoặc tên thương hiệu (VD:
                    &ldquo;Sony&rdquo;, &ldquo;Logitech&rdquo;, &ldquo;Asus&rdquo;).
                  </div>
                  <div className="text-[0.86rem] text-slate-600">
                    ✓ Xóa bỏ bớt các bộ lọc khoảng giá, tồn kho hoặc danh mục để
                    mở rộng phạm vi tìm kiếm.
                  </div>
                </div>

                <div className="mb-8">
                  <button
                    type="button"
                    className="bg-[#111111] text-white border-none py-2.5 px-5 rounded-md text-[0.9rem] cursor-pointer transition-colors hover:bg-[#333333]"
                    onClick={handleResetFilters}
                  >
                    Xóa tất cả bộ lọc &amp; tìm kiếm
                  </button>
                </div>

                {/* Gợi ý danh mục hàng đầu */}
                <div className="flex flex-col items-center gap-3 mb-9 w-full">
                  <span className="text-[0.86rem] font-bold text-slate-600 uppercase tracking-[0.05em]">
                    Khám phá các danh mục công nghệ hàng đầu:
                  </span>
                  <div className="flex flex-wrap gap-2 justify-center">
                    {categories.map((cat) => (
                      <button
                        key={cat.categoryId}
                        type="button"
                        className="bg-slate-100 border border-slate-300 text-slate-800 py-2 px-4.5 rounded-full text-[0.88rem] font-semibold cursor-pointer transition-colors hover:bg-slate-900 hover:text-white hover:border-slate-900"
                        onClick={() => {
                          setSelectedCategories([cat.categoryId]);
                          setOnSaleOnly(false);
                          setInStockOnly(false);
                          setMinPrice(undefined);
                          setMaxPrice(undefined);
                          setSearch("");
                          setSortBy("newest");
                          setPage(1);
                          syncUrl({
                            categories: [cat.categoryId],
                            onSale: false,
                            inStock: false,
                            minPrice: undefined,
                            maxPrice: undefined,
                            search: "",
                            sortBy: "newest",
                            page: 1,
                          });
                        }}
                      >
                        {cat.categoryName}
                      </button>
                    ))}
                  </div>
                </div>

                {/* Gợi ý các sản phẩm nổi bật bán chạy */}
                {catalogProducts.length > 0 && (
                  <div className="w-full border-t border-slate-100 pt-8">
                    <h4 className="text-[1.15rem] font-bold text-slate-900 mb-6 text-left">
                      Sản phẩm công nghệ nổi bật gợi ý cho bạn
                    </h4>
                    <div className="grid grid-cols-1 sm:grid-cols-2 xl:grid-cols-3 gap-6 mb-10 max-sm:gap-4">
                      {catalogProducts.slice(0, 3).map((p: ProductBaseDto) => (
                        <ProductCard key={p.productId} product={p} />
                      ))}
                    </div>
                  </div>
                )}
              </div>
            ) : (
              <>
                <div className="grid grid-cols-1 sm:grid-cols-2 xl:grid-cols-3 gap-6 mb-10 max-sm:gap-4">
                  {products.map((product) => (
                    <ProductCard key={product.productId} product={product} />
                  ))}
                </div>

                <Pagination
                  currentPage={page}
                  totalPages={totalPages}
                  onPageChange={handlePageChange}
                />
              </>
            )}
          </div>
        </div>
      </div>
    </main>
  );
}

export default function ProductsPage() {
  return (
    <Suspense fallback={<p role="status">Đang tải sản phẩm…</p>}>
      <ProductsContent />
    </Suspense>
  );
}
