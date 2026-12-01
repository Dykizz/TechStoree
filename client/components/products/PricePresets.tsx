"use client";

import { cn } from "@/lib/utils";

export interface PricePreset {
  id: string;
  label: string;
  desc: string;
  min?: number;
  max?: number;
}

export const PRESETS: PricePreset[] = [
  { id: "all", label: "Tất cả mức giá", desc: "Toàn bộ dải giá" },
  {
    id: "under-2m",
    label: "Dưới 2 triệu",
    desc: "< 2.000.000 ₫",
    max: 2000000,
  },
  {
    id: "2m-5m",
    label: "2 - 5 triệu",
    desc: "2.000.000 - 5.000.000 ₫",
    min: 2000000,
    max: 5000000,
  },
  {
    id: "2m-10m",
    label: "2 - 10 triệu",
    desc: "2.000.000 - 10.000.000 ₫",
    min: 2000000,
    max: 10000000,
  },
  {
    id: "5m-10m",
    label: "5 - 10 triệu",
    desc: "5.000.000 - 10.000.000 ₫",
    min: 5000000,
    max: 10000000,
  },
  {
    id: "10m-20m",
    label: "10 - 20 triệu",
    desc: "10.000.000 - 20.000.000 ₫",
    min: 10000000,
    max: 20000000,
  },
  {
    id: "above-20m",
    label: "Trên 20 triệu",
    desc: "> 20.000.000 ₫",
    min: 20000000,
  },
];

interface PricePresetsProps {
  activePresetId?: string;
  onSelectPreset: (preset: PricePreset) => void;
  compact?: boolean;
}

export default function PricePresets({
  activePresetId,
  onSelectPreset,
  compact = false,
}: PricePresetsProps) {
  if (compact) {
    const compactPresets = PRESETS.filter((p) => p.id !== "2m-10m");
    return (
      <div className="flex flex-wrap gap-1.5">
        {compactPresets.map((preset) => {
          const isSelected = activePresetId === preset.id;
          return (
            <button
              key={preset.id}
              type="button"
              title={preset.desc}
              className={cn(
                "px-2.5 py-1.5 border rounded-lg text-[0.78rem] leading-tight cursor-pointer transition-all duration-150",
                isSelected
                  ? "border-brand/55 bg-[#fff5f5] text-brand font-semibold"
                  : "border-[#e5e5e7] bg-white text-[#444444] font-medium hover:border-[#c7c7cc] hover:text-ink"
              )}
              onClick={() => onSelectPreset(preset)}
            >
              {preset.id === "all" ? "Tất cả" : preset.label}
            </button>
          );
        })}
      </div>
    );
  }

  return (
    <div className="grid grid-cols-2 gap-2 mb-3.5 max-[480px]:grid-cols-1">
      {PRESETS.map((preset) => {
        const isSelected = activePresetId === preset.id;
        return (
          <button
            key={preset.id}
            type="button"
            className={cn(
              "flex flex-col items-start p-2 sm:px-2.5 border rounded-lg text-left cursor-pointer transition-all duration-150",
              isSelected
                ? "border-brand/55 bg-[#fff5f5] text-brand shadow-[0_1px_4px_rgba(189,32,45,0.08)] hover:bg-[#ffecee] hover:border-brand"
                : "border-[#e5e5e7] bg-white text-ink hover:border-[#c7c7cc] hover:bg-[#fafafa]"
            )}
            onClick={() => onSelectPreset(preset)}
          >
            <span className="text-[0.82rem] font-semibold leading-[1.25]">
              {preset.label}
            </span>
            <span
              className={cn(
                "text-[0.7rem] mt-0.5",
                isSelected ? "text-brand/75" : "text-[#888888]"
              )}
            >
              {preset.desc}
            </span>
          </button>
        );
      })}
    </div>
  );
}
