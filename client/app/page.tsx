"use client";

import Link from "next/link";
import { useMemo } from "react";
import CategoryShowcase from "@/components/home/CategoryShowcase";
import HomeHero from "@/components/home/HomeHero";
import ProductCard from "@/components/products/ProductCard";
import { ArrowRightIcon } from "@/components/ui/icons";
import { useCategories } from "@/hooks/queries/useCategories";
import { useProducts } from "@/hooks/queries/useProducts";

function ProductGridSkeleton() {
  return (
    <div
      className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-5"
      aria-busy="true"
      aria-label="Đang tải sản phẩm"
    >
      {Array.from({ length: 8 }).map((_, idx) => (
        <div
          key={idx}
          className="bg-white border border-[#ebebeb] rounded-2xl overflow-hidden flex flex-col animate-pulse"
        >
          <div className="aspect-[4/3] bg-[#f3f3f5]" />
          <div className="p-4 flex flex-col gap-2.5">
            <div className="h-3 w-20 bg-[#efefef] rounded" />
            <div className="h-4 w-4/5 bg-[#e8e8eb] rounded" />
            <div className="h-4 w-2/3 bg-[#e8e8eb] rounded" />
            <div className="mt-2 h-5 w-1/2 bg-[#efefef] rounded" />
          </div>
        </div>
      ))}
    </div>
  );
}

export default function HomePage() {
  const {
    data: categories = [],
    isLoading: loadingCats,
    error: catError,
    refetch: refetchCats,
  } = useCategories();

  const {
    data: featuredData,
    isLoading: loadingFeatured,
    error: featuredError,
    refetch: refetchFeatured,
  } = useProducts({ pageSize: 8 });

  const { data: catalogData } = useProducts({ pageSize: 100 });

  const { data: salesData, refetch: refetchSales } = useProducts({
    pageSize: 4,
    onSale: true,
  });

  const products = featuredData?.items || [];
  const sales = salesData?.items || [];
  const loading = loadingCats || loadingFeatured;
  const hasError = !!catError || !!featuredError;
  const error = hasError
    ? "Chưa thể tải sản phẩm. Vui lòng kiểm tra kết nối hoặc thử lại."
    : "";

  const categoryCountMap = useMemo(() => {
    const map = new Map<number, number>();
    for (const item of catalogData?.items ?? []) {
      map.set(item.categoryId, (map.get(item.categoryId) ?? 0) + 1);
    }
    return map;
  }, [catalogData?.items]);

  const handleRetry = () => {
    void refetchCats();
    void refetchFeatured();
    void refetchSales();
  };

  return (
    <main className="text-ink bg-white">
      <HomeHero />

      {/* DANH MỤC SẢN PHẨM (LƯỚI 3x2 CÓ ICON & MÔ TẢ) */}
      <section id="explore" className="py-14 max-md:py-10 scroll-mt-24">
        <div className="max-w-[1280px] mx-auto px-6 max-md:px-4">
          <div className="flex items-end max-md:items-start justify-between max-md:flex-col gap-4 mb-7">
            <h2 className="text-2xl sm:text-3xl tracking-tight font-semibold text-ink">
              Danh mục sản phẩm
            </h2>
            <Link
              href="/products"
              className="inline-flex items-center gap-1.5 text-ink text-sm no-underline font-semibold hover:text-brand transition-colors"
            >
              <span>Tất cả sản phẩm</span>
              <ArrowRightIcon className="w-4 h-4 shrink-0" />
            </Link>
          </div>

          <CategoryShowcase
            categories={categories}
            categoryCountMap={categoryCountMap}
            loading={loadingCats}
          />
        </div>
      </section>

      {/* ƯU ĐÃI ĐANG DIỄN RA (NỀN SURFACE XEN KẼ) */}
      {!error && sales.length > 0 && (
        <section className="py-14 max-md:py-10 scroll-mt-24 bg-surface border-y border-border/60">
          <div className="max-w-[1280px] mx-auto px-6 max-md:px-4">
            <div className="flex items-end max-md:items-start justify-between max-md:flex-col gap-4 mb-7">
              <h2 className="text-2xl sm:text-3xl tracking-tight font-semibold text-ink">
                Sản phẩm đang giảm giá
              </h2>
              <Link
                href="/products?onSale=true"
                className="inline-flex items-center gap-1.5 text-ink text-sm no-underline font-semibold hover:text-brand transition-colors"
              >
                <span>Xem tất cả ưu đãi</span>
                <ArrowRightIcon className="w-4 h-4 shrink-0" />
              </Link>
            </div>
            <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-5">
              {sales.map((product) => (
                <ProductCard key={product.productId} product={product} />
              ))}
            </div>
          </div>
        </section>
      )}

      {/* SẢN PHẨM NỔI BẬT */}
      <section className="py-14 max-md:py-10 scroll-mt-24 bg-white">
        <div className="max-w-[1280px] mx-auto px-6 max-md:px-4">
          <div className="flex items-end max-md:items-start justify-between max-md:flex-col gap-4 mb-7">
            <h2 className="text-2xl sm:text-3xl tracking-tight font-semibold text-ink">
              Sản phẩm nổi bật
            </h2>
            <Link
              href="/products"
              className="inline-flex items-center gap-1.5 text-ink text-sm no-underline font-semibold hover:text-brand transition-colors"
            >
              <span>Xem tất cả sản phẩm</span>
              <ArrowRightIcon className="w-4 h-4 shrink-0" />
            </Link>
          </div>

          {loading ? (
            <ProductGridSkeleton />
          ) : error ? (
            <div
              className="py-12 px-6 bg-surface border border-border rounded-2xl text-center text-sm"
              role="alert"
            >
              <p className="text-brand font-medium mb-4">{error}</p>
              <button
                type="button"
                className="inline-flex items-center justify-center border-none bg-brand text-white rounded-lg px-5 py-2.5 text-sm font-semibold cursor-pointer transition-colors hover:bg-brand-hover"
                onClick={handleRetry}
              >
                Thử lại
              </button>
            </div>
          ) : products.length === 0 ? (
            <p className="py-10 text-muted leading-relaxed text-sm">
              Cửa hàng chưa có sản phẩm. Hãy quay lại sau.
            </p>
          ) : (
            <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-5">
              {products.map((product) => (
                <ProductCard key={product.productId} product={product} />
              ))}
            </div>
          )}
        </div>
      </section>
    </main>
  );
}
