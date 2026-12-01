"use client";

import { useEffect, useRef, useState, type KeyboardEvent } from "react";
import { useClickOutside } from "@/hooks/useClickOutside";
import { cn } from "@/lib/utils";

export type SortOption =
  | "relevance"
  | "newest"
  | "price-asc"
  | "price-desc"
  | "name-asc"
  | "name-desc";

interface SortOptionItem {
  value: SortOption;
  label: string;
}

const BASE_SORT_OPTIONS: SortOptionItem[] = [
  { value: "newest", label: "Mới nhất" },
  { value: "price-asc", label: "Giá thấp đến cao" },
  { value: "price-desc", label: "Giá cao đến thấp" },
  { value: "name-asc", label: "Tên A – Z" },
  { value: "name-desc", label: "Tên Z – A" },
];

interface SortDropdownProps {
  value: SortOption;
  showRelevance?: boolean;
  onChange: (value: SortOption) => void;
}

export default function SortDropdown({
  value,
  showRelevance = false,
  onChange,
}: SortDropdownProps) {
  const [isOpen, setIsOpen] = useState(false);
  const containerRef = useRef<HTMLDivElement>(null);

  useClickOutside(containerRef, () => setIsOpen(false), isOpen);

  useEffect(() => {
    if (!isOpen) return;
    const handleKeyDown = (e: globalThis.KeyboardEvent) => {
      if (e.key === "Escape") setIsOpen(false);
    };
    window.addEventListener("keydown", handleKeyDown);
    return () => window.removeEventListener("keydown", handleKeyDown);
  }, [isOpen]);

  const options: SortOptionItem[] = showRelevance
    ? [{ value: "relevance", label: "Phù hợp nhất" }, ...BASE_SORT_OPTIONS]
    : BASE_SORT_OPTIONS;

  const activeOption =
    options.find((opt) => opt.value === value) ?? options[0];

  const handleTriggerKeyDown = (e: KeyboardEvent<HTMLButtonElement>) => {
    if (e.key === "ArrowDown" || e.key === "ArrowUp") {
      e.preventDefault();
      if (!isOpen) {
        setIsOpen(true);
        return;
      }
      const idx = options.findIndex((o) => o.value === value);
      const nextIdx =
        e.key === "ArrowDown"
          ? (idx + 1) % options.length
          : (idx - 1 + options.length) % options.length;
      onChange(options[nextIdx].value);
    }
  };

  return (
    <div className="relative inline-block" ref={containerRef}>
      <button
        type="button"
        onClick={() => setIsOpen((prev) => !prev)}
        onKeyDown={handleTriggerKeyDown}
        aria-haspopup="listbox"
        aria-expanded={isOpen}
        aria-label="Sắp xếp sản phẩm"
        className={cn(
          "inline-flex items-center gap-2 py-2 px-4 rounded-full border-[1.5px] bg-white text-[0.88rem] cursor-pointer transition-all duration-200 whitespace-nowrap select-none shadow-[0_2px_8px_rgba(0,0,0,0.04)]",
          isOpen
            ? "border-brand shadow-[0_0_0_4px_rgba(189,32,45,0.12),0_4px_16px_rgba(0,0,0,0.08)]"
            : "border-slate-200 hover:border-slate-300"
        )}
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
          className="text-muted shrink-0"
          aria-hidden="true"
        >
          <path d="m3 16 4 4 4-4" />
          <path d="M7 20V4" />
          <path d="m21 8-4-4-4 4" />
          <path d="M17 4v16" />
        </svg>
        <span className="text-muted font-normal max-sm:hidden">Sắp xếp:</span>
        <span className="font-semibold text-ink">{activeOption.label}</span>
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
            "text-muted shrink-0 transition-transform duration-200",
            isOpen && "rotate-180 text-brand"
          )}
          aria-hidden="true"
        >
          <path d="m6 9 6 6 6-6" />
        </svg>
      </button>

      {isOpen && (
        <ul
          role="listbox"
          aria-label="Tùy chọn sắp xếp"
          className="absolute right-0 top-[calc(100%+8px)] min-w-[210px] bg-white border border-[#e5e5e7] rounded-2xl shadow-[0_12px_32px_rgba(0,0,0,0.1)] p-1.5 z-50 list-none m-0 animate-[popoverFadeIn_0.16s_ease-out]"
        >
          {options.map((opt) => {
            const isSelected = opt.value === activeOption.value;
            return (
              <li key={opt.value} role="option" aria-selected={isSelected}>
                <button
                  type="button"
                  onClick={() => {
                    onChange(opt.value);
                    setIsOpen(false);
                  }}
                  className={cn(
                    "w-full flex items-center justify-between gap-3 px-3.5 py-2.5 rounded-xl text-[0.87rem] text-left border-none cursor-pointer transition-colors",
                    isSelected
                      ? "bg-[#fff5f5] text-brand font-semibold"
                      : "bg-transparent text-ink font-medium hover:bg-[#f5f5f7]"
                  )}
                >
                  <span>{opt.label}</span>
                  {isSelected && (
                    <svg
                      width="15"
                      height="15"
                      viewBox="0 0 24 24"
                      fill="none"
                      stroke="currentColor"
                      strokeWidth="2.5"
                      strokeLinecap="round"
                      strokeLinejoin="round"
                      className="text-brand shrink-0"
                      aria-hidden="true"
                    >
                      <polyline points="20 6 9 17 4 12" />
                    </svg>
                  )}
                </button>
              </li>
            );
          })}
        </ul>
      )}
    </div>
  );
}
