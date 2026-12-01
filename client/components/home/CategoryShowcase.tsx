"use client";

import Link from "next/link";
import type { CategoryDto } from "@/lib/types/product";

export interface CategoryVisual {
  subtitle: string;
  icon: React.ReactNode;
}

export function getCategoryVisual(categoryName: string): CategoryVisual {
  const lower = categoryName.toLowerCase();

  if (lower.includes("laptop") || lower.includes("máy tính")) {
    return {
      subtitle: "Ultrabook, văn phòng & hiệu năng cao",
      icon: (
        <svg
          width="20"
          height="20"
          viewBox="0 0 24 24"
          fill="none"
          stroke="currentColor"
          strokeWidth="1.9"
          strokeLinecap="round"
          strokeLinejoin="round"
          aria-hidden="true"
        >
          <path d="M20 16V7a2 2 0 0 0-2-2H6a2 2 0 0 0-2 2v9m16 0H4m16 0 1.28 2.55a1 1 0 0 1-.9 1.45H3.62a1 1 0 0 1-.9-1.45L4 16" />
        </svg>
      ),
    };
  }

  if (lower.includes("tai nghe") || lower.includes("âm thanh")) {
    return {
      subtitle: "Chống ồn chủ động, không dây & Hi-Fi",
      icon: (
        <svg
          width="20"
          height="20"
          viewBox="0 0 24 24"
          fill="none"
          stroke="currentColor"
          strokeWidth="1.9"
          strokeLinecap="round"
          strokeLinejoin="round"
          aria-hidden="true"
        >
          <path d="M3 14h3a2 2 0 0 1 2 2v3a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-7a9 9 0 0 1 18 0v7a2 2 0 0 1-2 2h-1a2 2 0 0 1-2-2v-3a2 2 0 0 1 2-2h3" />
        </svg>
      ),
    };
  }

  if (lower.includes("bàn phím") || lower.includes("chuột")) {
    return {
      subtitle: "Switch cơ học, công thái học & gaming",
      icon: (
        <svg
          width="20"
          height="20"
          viewBox="0 0 24 24"
          fill="none"
          stroke="currentColor"
          strokeWidth="1.9"
          strokeLinecap="round"
          strokeLinejoin="round"
          aria-hidden="true"
        >
          <rect width="20" height="14" x="2" y="5" rx="2" />
          <path d="M6 9h.01M10 9h.01M14 9h.01M18 9h.01M8 13h8" />
        </svg>
      ),
    };
  }

  if (lower.includes("nhà thông minh") || lower.includes("smarthome")) {
    return {
      subtitle: "Loa thông minh, hub & điều khiển giọng nói",
      icon: (
        <svg
          width="20"
          height="20"
          viewBox="0 0 24 24"
          fill="none"
          stroke="currentColor"
          strokeWidth="1.9"
          strokeLinecap="round"
          strokeLinejoin="round"
          aria-hidden="true"
        >
          <path d="M15 21v-8a1 1 0 0 0-1-1h-4a1 1 0 0 0-1 1v8" />
          <path d="M3 10a2 2 0 0 1 .709-1.528l7-5.999a2 2 0 0 1 2.582 0l7 5.999A2 2 0 0 1 21 10v9a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2z" />
        </svg>
      ),
    };
  }

  if (lower.includes("màn hình")) {
    return {
      subtitle: "Độ phân giải 4K, chuẩn màu & tần số quét cao",
      icon: (
        <svg
          width="20"
          height="20"
          viewBox="0 0 24 24"
          fill="none"
          stroke="currentColor"
          strokeWidth="1.9"
          strokeLinecap="round"
          strokeLinejoin="round"
          aria-hidden="true"
        >
          <rect width="20" height="14" x="2" y="3" rx="2" />
          <path d="M8 21h8M12 17v4" />
        </svg>
      ),
    };
  }

  if (
    lower.includes("phụ kiện") ||
    lower.includes("cáp") ||
    lower.includes("pin")
  ) {
    return {
      subtitle: "Sạc nhanh GaN, cáp truyền dữ liệu & pin dự phòng",
      icon: (
        <svg
          width="20"
          height="20"
          viewBox="0 0 24 24"
          fill="none"
          stroke="currentColor"
          strokeWidth="1.9"
          strokeLinecap="round"
          strokeLinejoin="round"
          aria-hidden="true"
        >
          <rect width="16" height="10" x="2" y="7" rx="2" />
          <path d="M22 11v2M11 10l-2 2h3l-2 2" />
        </svg>
      ),
    };
  }

  return {
    subtitle: "Thiết bị công nghệ chính hãng chọn lọc",
    icon: (
      <svg
        width="20"
        height="20"
        viewBox="0 0 24 24"
        fill="none"
        stroke="currentColor"
        strokeWidth="1.9"
        strokeLinecap="round"
        strokeLinejoin="round"
        aria-hidden="true"
      >
        <rect width="7" height="7" x="3" y="3" rx="1" />
        <rect width="7" height="7" x="14" y="3" rx="1" />
        <rect width="7" height="7" x="14" y="14" rx="1" />
        <rect width="7" height="7" x="3" y="14" rx="1" />
      </svg>
    ),
  };
}

interface CategoryShowcaseProps {
  categories: CategoryDto[];
  categoryCountMap: Map<number, number>;
  loading?: boolean;
}

export default function CategoryShowcase({
  categories,
  categoryCountMap,
  loading = false,
}: CategoryShowcaseProps) {
  if (loading && categories.length === 0) {
    return (
      <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-4">
        {Array.from({ length: 6 }).map((_, idx) => (
          <div
            key={idx}
            className="h-[136px] rounded-2xl border border-[#ebebeb] bg-white p-5 animate-pulse flex flex-col justify-between"
          >
            <div className="flex items-center justify-between">
              <div className="w-11 h-11 rounded-xl bg-[#f3f3f5]" />
              <div className="w-20 h-6 rounded-full bg-[#f3f3f5]" />
            </div>
            <div className="flex flex-col gap-2">
              <div className="h-4 w-2/3 rounded bg-[#efefef]" />
              <div className="h-3 w-4/5 rounded bg-[#f5f5f7]" />
            </div>
          </div>
        ))}
      </div>
    );
  }

  return (
    <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-4">
      {categories.map((cat) => {
        const count = categoryCountMap.get(cat.categoryId);
        const visual = getCategoryVisual(cat.categoryName);

        return (
          <Link
            key={cat.categoryId}
            href={`/products?category=${cat.categoryId}`}
            className="group flex flex-col justify-between gap-4 p-5 bg-white rounded-2xl text-ink no-underline border border-[#ebebeb] shadow-[0_2px_8px_rgba(0,0,0,0.02)] transition-all duration-200 hover:-translate-y-0.5 hover:border-brand/45 hover:shadow-[0_12px_28px_rgba(0,0,0,0.06)] focus-visible:outline-2 focus-visible:outline-brand focus-visible:outline-offset-2"
          >
            <div className="flex items-center justify-between gap-3">
              <span className="w-11 h-11 rounded-xl bg-[#f5f5f7] text-ink flex items-center justify-center transition-colors duration-200 group-hover:bg-[#fff5f5] group-hover:text-brand shrink-0">
                {visual.icon}
              </span>

              {count !== undefined && (
                <span className="inline-flex items-center px-2.5 py-1 rounded-full bg-[#f5f5f7] text-[0.74rem] font-semibold text-muted tabular-nums transition-colors group-hover:bg-[#fff5f5] group-hover:text-brand">
                  {count} sản phẩm
                </span>
              )}
            </div>

            <div className="flex items-end justify-between gap-3">
              <div className="min-w-0">
                <strong className="block text-[1.02rem] font-semibold text-ink group-hover:text-brand transition-colors leading-snug">
                  {cat.categoryName}
                </strong>
                <p className="mt-1 text-[0.82rem] text-muted leading-snug line-clamp-1">
                  {visual.subtitle}
                </p>
              </div>
              <span
                className="w-7 h-7 rounded-full bg-[#f5f5f7] text-muted flex items-center justify-center shrink-0 transition-all duration-200 group-hover:bg-brand group-hover:text-white group-hover:translate-x-0.5"
                aria-hidden="true"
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
                >
                  <path d="M5 12h14" />
                  <path d="m12 5 7 7-7 7" />
                </svg>
              </span>
            </div>
          </Link>
        );
      })}
    </div>
  );
}
