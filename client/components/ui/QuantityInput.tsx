"use client";

import { useState, type KeyboardEvent, type MouseEvent } from "react";
import { cn } from "@/lib/utils";

export interface QuantityInputProps {
  value: number;
  min?: number;
  max: number;
  disabled?: boolean;
  emptyDisplay?: string;
  commitOnBlurOnly?: boolean;
  onChange: (nextQty: number) => void;
  size?: "sm" | "md";
  className?: string;
  ariaLabel?: string;
  stopPropagation?: boolean;
  allowDecrementToZero?: boolean;
}

export default function QuantityInput({
  value,
  min = 1,
  max,
  disabled = false,
  emptyDisplay = "-",
  commitOnBlurOnly = false,
  onChange,
  size = "md",
  className = "",
  ariaLabel = "Số lượng",
  stopPropagation = false,
  allowDecrementToZero = false,
}: QuantityInputProps) {
  const [draft, setDraft] = useState<string | null>(null);
  const safeMax = Math.max(min, max);
  const displayedValue = disabled
    ? emptyDisplay
    : draft !== null
      ? draft
      : String(value);

  const clamp = (n: number) => Math.min(Math.max(n, min), safeMax);

  const commitDraft = () => {
    if (draft === null) return;
    const trimmed = draft.trim();
    const parsed = Number.parseInt(trimmed, 10);
    const nextValue = Number.isNaN(parsed) ? min : clamp(parsed);
    setDraft(null);
    if (nextValue !== value) {
      onChange(nextValue);
    }
  };

  const handleStop = (e: MouseEvent) => {
    if (stopPropagation) {
      e.preventDefault();
      e.stopPropagation();
    }
  };

  const handleKeyDown = (e: KeyboardEvent<HTMLInputElement>) => {
    if (e.key === "Enter") {
      e.preventDefault();
      commitDraft();
      e.currentTarget.blur();
    } else if (e.key === "Escape") {
      e.preventDefault();
      setDraft(null);
      e.currentTarget.blur();
    }
  };

  const isSmall = size === "sm";

  return (
    <div
      className={cn(
        "inline-flex items-center border overflow-hidden",
        isSmall ? "rounded-md" : "rounded-lg",
        disabled
          ? "bg-[#f7f7f8] border-[#e5e5e5] cursor-not-allowed"
          : "bg-white border-[#d5d5d5] focus-within:border-ink",
        className
      )}
      onClick={stopPropagation ? (e) => e.stopPropagation() : undefined}
    >
      <button
        type="button"
        className={cn(
          "bg-transparent border-0 flex items-center justify-center cursor-pointer text-[#333333] select-none transition-colors duration-150 hover:enabled:bg-[#f0f0f0] disabled:text-[#cccccc] disabled:cursor-not-allowed",
          isSmall ? "w-7 h-7 text-sm" : "w-9 h-9 text-[1.1rem]"
        )}
        disabled={disabled || (!allowDecrementToZero && value <= min)}
        onClick={(e) => {
          handleStop(e);
          setDraft(null);
          onChange(allowDecrementToZero ? value - 1 : Math.max(value - 1, min));
        }}
        aria-label="Giảm số lượng"
      >
        -
      </button>

      <input
        type="text"
        inputMode="numeric"
        pattern="[0-9]*"
        aria-label={ariaLabel}
        disabled={disabled}
        value={displayedValue}
        onClick={stopPropagation ? (e) => e.stopPropagation() : undefined}
        onFocus={(e) => {
          if (disabled) return;
          setDraft(String(value));
          e.currentTarget.select();
        }}
        onChange={(e) => {
          if (disabled) return;
          const digitsOnly = e.target.value.replace(/\D+/g, "");
          if (digitsOnly === "") {
            setDraft("");
            return;
          }
          const parsed = Number.parseInt(digitsOnly, 10);
          if (Number.isNaN(parsed)) return;

          const clampedUpper = parsed > safeMax ? safeMax : parsed;
          setDraft(String(clampedUpper));

          if (!commitOnBlurOnly && clampedUpper >= min) {
            onChange(clampedUpper);
          }
        }}
        onBlur={commitDraft}
        onKeyDown={handleKeyDown}
        className={cn(
          "text-center font-semibold border-0 bg-transparent outline-none tabular-nums focus-visible:outline-none",
          disabled ? "text-[#999999] cursor-not-allowed" : "text-[#111111]",
          isSmall ? "w-10 h-7 text-[0.86rem]" : "w-12 h-9 text-[0.95rem]"
        )}
      />

      <button
        type="button"
        className={cn(
          "bg-transparent border-0 flex items-center justify-center cursor-pointer text-[#333333] select-none transition-colors duration-150 hover:enabled:bg-[#f0f0f0] disabled:text-[#cccccc] disabled:cursor-not-allowed",
          isSmall ? "w-7 h-7 text-sm" : "w-9 h-9 text-[1.1rem]"
        )}
        disabled={disabled || value >= safeMax}
        onClick={(e) => {
          handleStop(e);
          setDraft(null);
          onChange(Math.min(value + 1, safeMax));
        }}
        aria-label="Tăng số lượng"
      >
        +
      </button>
    </div>
  );
}
