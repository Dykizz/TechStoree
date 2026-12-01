"use client";

import { cn } from "@/lib/utils";

export interface PaginationProps {
  currentPage: number;
  totalPages: number;
  onPageChange: (page: number) => void;
  className?: string;
  prevLabel?: string;
  nextLabel?: string;
}

type PageToken = number | "ellipsis-left" | "ellipsis-right";

function buildPageTokens(currentPage: number, totalPages: number): PageToken[] {
  if (totalPages <= 5) {
    return Array.from({ length: totalPages }, (_, i) => i + 1);
  }

  if (currentPage <= 3) {
    return [1, 2, 3, "ellipsis-right", totalPages];
  }

  if (currentPage >= totalPages - 2) {
    return [1, "ellipsis-left", totalPages - 2, totalPages - 1, totalPages];
  }

  return [
    1,
    "ellipsis-left",
    currentPage - 1,
    currentPage,
    currentPage + 1,
    "ellipsis-right",
    totalPages,
  ];
}

export default function Pagination({
  currentPage,
  totalPages,
  onPageChange,
  className = "",
  prevLabel = "Trước",
  nextLabel = "Sau",
}: PaginationProps) {
  if (totalPages <= 1) return null;

  const safeCurrent = Math.min(Math.max(currentPage, 1), totalPages);
  const tokens = buildPageTokens(safeCurrent, totalPages);

  return (
    <nav
      role="navigation"
      aria-label="Phân trang"
      className={cn("flex items-center justify-center gap-1 mt-8 py-3 flex-wrap", className)}
    >
      <button
        type="button"
        className="inline-flex items-center gap-1 h-9 px-2.5 sm:px-3 rounded-lg border border-transparent bg-transparent text-sm font-medium text-neutral-700 cursor-pointer select-none transition-colors duration-150 hover:enabled:bg-neutral-100 hover:enabled:text-ink disabled:opacity-40 disabled:cursor-not-allowed"
        disabled={safeCurrent <= 1}
        onClick={() => onPageChange(Math.max(safeCurrent - 1, 1))}
        aria-label="Trang trước"
      >
        <svg
          width="15"
          height="15"
          viewBox="0 0 24 24"
          fill="none"
          stroke="currentColor"
          strokeWidth="2"
          strokeLinecap="round"
          strokeLinejoin="round"
          aria-hidden="true"
        >
          <path d="m15 18-6-6 6-6" />
        </svg>
        <span>{prevLabel}</span>
      </button>

      <ul className="flex items-center gap-1 list-none p-0 m-0">
        {tokens.map((token) => {
          if (token === "ellipsis-left" || token === "ellipsis-right") {
            return (
              <li key={token} aria-hidden="true">
                <span className="inline-flex items-center justify-center w-9 h-9 text-neutral-500">
                  <svg
                    width="16"
                    height="16"
                    viewBox="0 0 24 24"
                    fill="none"
                    stroke="currentColor"
                    strokeWidth="2"
                    strokeLinecap="round"
                    strokeLinejoin="round"
                  >
                    <circle cx="12" cy="12" r="1" />
                    <circle cx="19" cy="12" r="1" />
                    <circle cx="5" cy="12" r="1" />
                  </svg>
                </span>
              </li>
            );
          }

          const isActive = token === safeCurrent;
          return (
            <li key={token}>
              <button
                type="button"
                onClick={() => {
                  if (!isActive) onPageChange(token);
                }}
                aria-current={isActive ? "page" : undefined}
                aria-label={`Trang ${token}`}
                className={cn(
                  "inline-flex items-center justify-center min-w-9 h-9 px-2.5 rounded-lg text-sm tabular-nums cursor-pointer select-none transition-colors duration-150",
                  isActive
                    ? "bg-white border border-neutral-300 text-ink font-semibold shadow-[0_1px_2px_rgba(0,0,0,0.06)]"
                    : "bg-transparent border border-transparent text-neutral-600 font-medium hover:bg-neutral-100 hover:text-ink"
                )}
              >
                {token}
              </button>
            </li>
          );
        })}
      </ul>

      <button
        type="button"
        className="inline-flex items-center gap-1 h-9 px-2.5 sm:px-3 rounded-lg border border-transparent bg-transparent text-sm font-medium text-neutral-700 cursor-pointer select-none transition-colors duration-150 hover:enabled:bg-neutral-100 hover:enabled:text-ink disabled:opacity-40 disabled:cursor-not-allowed"
        disabled={safeCurrent >= totalPages}
        onClick={() => onPageChange(Math.min(safeCurrent + 1, totalPages))}
        aria-label="Trang sau"
      >
        <span>{nextLabel}</span>
        <svg
          width="15"
          height="15"
          viewBox="0 0 24 24"
          fill="none"
          stroke="currentColor"
          strokeWidth="2"
          strokeLinecap="round"
          strokeLinejoin="round"
          aria-hidden="true"
        >
          <path d="m9 18 6-6-6-6" />
        </svg>
      </button>
    </nav>
  );
}
