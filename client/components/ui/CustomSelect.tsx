"use client";

import { useEffect, useRef, useState, type KeyboardEvent, type ReactNode } from "react";
import { useClickOutside } from "@/hooks/useClickOutside";
import { cn } from "@/lib/utils";

export interface CustomSelectOption {
  value: string;
  label: string;
}

interface CustomSelectProps {
  id?: string;
  value: string;
  options: CustomSelectOption[];
  onChange: (value: string) => void;
  disabled?: boolean;
  placeholder?: string;
  ariaLabel?: string;
  prefix?: string;
  icon?: ReactNode;
  tone?: "brand" | "neutral";
  variant?: "pill" | "rounded";
  className?: string;
}

export default function CustomSelect({
  id,
  value,
  options,
  onChange,
  disabled = false,
  placeholder = "Chọn...",
  ariaLabel,
  prefix,
  icon,
  tone = "brand",
  variant = "pill",
  className,
}: CustomSelectProps) {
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

  const activeOption = options.find((opt) => opt.value === value);

  const handleTriggerKeyDown = (e: KeyboardEvent<HTMLButtonElement>) => {
    if (disabled) return;
    if (e.key === "ArrowDown" || e.key === "ArrowUp") {
      e.preventDefault();
      if (!isOpen) {
        setIsOpen(true);
        return;
      }
      if (options.length === 0) return;
      const idx = options.findIndex((o) => o.value === value);
      const nextIdx =
        e.key === "ArrowDown"
          ? (idx + 1) % options.length
          : (idx - 1 + options.length) % options.length;
      onChange(options[nextIdx].value);
    }
  };

  const isNeutral = tone === "neutral";

  return (
    <div className={cn("relative w-full min-w-0", className)} ref={containerRef}>
      <button
        id={id}
        type="button"
        disabled={disabled}
        onClick={() => !disabled && setIsOpen((prev) => !prev)}
        onKeyDown={handleTriggerKeyDown}
        aria-haspopup="listbox"
        aria-expanded={isOpen}
        aria-label={ariaLabel}
        className={cn(
          "w-full h-10 text-[0.86rem] text-left flex items-center justify-between gap-2.5 transition-all duration-200 select-none cursor-pointer disabled:opacity-60 disabled:cursor-not-allowed focus:outline-none focus-visible:outline-none",
          variant === "rounded"
            ? "px-3.5 rounded-xl border"
            : "px-4 rounded-full border-[1.5px] shadow-[0_2px_8px_rgba(0,0,0,0.04)]",
          isNeutral
            ? isOpen
              ? "bg-white border-[#64748b] ring-2 ring-[#111827]/10 shadow-[0_4px_14px_rgba(0,0,0,0.06)]"
              : "bg-[#f9fafb] border-[#e5e7eb] hover:bg-white hover:border-[#cbd5e1] focus-visible:border-[#64748b] focus-visible:ring-2 focus-visible:ring-[#111827]/10"
            : isOpen
              ? "bg-white border-brand shadow-[0_0_0_4px_rgba(189,32,45,0.12),0_4px_16px_rgba(0,0,0,0.08)]"
              : "bg-white border-slate-200 hover:border-slate-300 focus-visible:border-brand focus-visible:shadow-[0_0_0_4px_rgba(189,32,45,0.12)]"
        )}
      >
        <span className="flex items-center gap-2 min-w-0">
          {(icon || prefix) && (
            <span className="inline-flex items-center gap-1.5 text-[#6b7280] font-medium shrink-0">
              {icon}
              {prefix && <span className="text-[0.82rem]">{prefix}</span>}
            </span>
          )}
          <span
            className={cn(
              "truncate",
              activeOption ? "font-semibold text-ink" : "font-normal text-[#909098]"
            )}
          >
            {activeOption ? activeOption.label : placeholder}
          </span>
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
            "text-muted shrink-0 transition-transform duration-200",
            isOpen && (isNeutral ? "rotate-180 text-[#111827]" : "rotate-180 text-brand")
          )}
          aria-hidden="true"
        >
          <path d="m6 9 6 6 6-6" />
        </svg>
      </button>

      {isOpen && (
        <ul
          role="listbox"
          aria-label={ariaLabel}
          className="absolute left-0 min-w-full w-max max-w-[calc(100vw-2rem)] top-[calc(100%+8px)] max-h-[260px] overflow-y-auto bg-white border border-[#e5e5e7] rounded-2xl shadow-[0_12px_32px_rgba(0,0,0,0.1)] p-1.5 z-50 list-none m-0 animate-[popoverFadeIn_0.16s_ease-out]"
        >
          {options.map((opt) => {
            const isSelected = opt.value === value;
            return (
              <li key={opt.value} role="option" aria-selected={isSelected}>
                <button
                  type="button"
                  onClick={() => {
                    onChange(opt.value);
                    setIsOpen(false);
                  }}
                  className={cn(
                    "w-full flex items-center justify-between gap-3 px-3.5 py-2.5 rounded-xl text-[0.87rem] text-left border-none cursor-pointer transition-colors focus:outline-none focus-visible:outline-none",
                    isSelected
                      ? isNeutral
                        ? "bg-[#f3f4f6] text-[#111827] font-semibold"
                        : "bg-[#fff5f5] text-brand font-semibold"
                      : "bg-transparent text-ink font-medium hover:bg-[#f5f5f7]"
                  )}
                >
                  <span className="truncate">{opt.label}</span>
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
                      className={cn("shrink-0", isNeutral ? "text-[#111827]" : "text-brand")}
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
