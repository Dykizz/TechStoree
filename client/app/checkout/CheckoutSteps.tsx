"use client";

import { cn } from "@/lib/utils";

interface CheckoutStepsProps {
  currentStep: 1 | 2 | 3;
  isBuyNow?: boolean;
}

export default function CheckoutSteps({
  currentStep,
  isBuyNow = false,
}: CheckoutStepsProps) {
  const steps = [
    {
      number: 1,
      label: isBuyNow ? "Chọn sản phẩm" : "Giỏ hàng",
    },
    {
      number: 2,
      label: "Thông tin & Thanh toán",
    },
    {
      number: 3,
      label: "Hoàn tất đơn hàng",
    },
  ];

  return (
    <div
      role="navigation"
      aria-label="Các bước đặt hàng"
      className="w-full py-1"
    >
      <div className="grid grid-cols-3 items-start">
        {steps.map((step, index) => {
          const isDone = step.number < currentStep;
          const isActive = step.number === currentStep;
          const leftDone = index > 0 && index < currentStep;
          const rightDone = index < steps.length - 1 && step.number < currentStep;

          return (
            <div
              key={step.number}
              aria-current={isActive ? "step" : undefined}
              className="flex flex-col items-center min-w-0"
            >
              {/* Node + Horizontal Connecting Lines */}
              <div className="flex items-center w-full">
                <div
                  className={cn(
                    "flex-1 h-[2px] transition-colors",
                    index === 0
                      ? "bg-transparent"
                      : leftDone
                        ? "bg-[#16a34a]"
                        : "bg-[#d4d4d8]"
                  )}
                  aria-hidden="true"
                />

                <span
                  className={cn(
                    "flex flex-none items-center justify-center w-7 h-7 rounded-full text-xs font-semibold tabular-nums transition-all",
                    isDone
                      ? "bg-[#f0fdf4] border-[1.5px] border-[#16a34a] text-[#16a34a]"
                      : isActive
                        ? "bg-brand text-white ring-4 ring-[#fee2e2]"
                        : "bg-white border-[1.5px] border-[#d4d4d8] text-muted"
                  )}
                  aria-hidden="true"
                >
                  {isDone ? (
                    <svg
                      width="14"
                      height="14"
                      viewBox="0 0 24 24"
                      fill="none"
                      stroke="currentColor"
                      strokeWidth="2.8"
                      strokeLinecap="round"
                      strokeLinejoin="round"
                    >
                      <path d="M20 6 9 17l-5-5" />
                    </svg>
                  ) : (
                    step.number
                  )}
                </span>

                <div
                  className={cn(
                    "flex-1 h-[2px] transition-colors",
                    index === steps.length - 1
                      ? "bg-transparent"
                      : rightDone
                        ? "bg-[#16a34a]"
                        : "bg-[#d4d4d8]"
                  )}
                  aria-hidden="true"
                />
              </div>

              {/* Step Label */}
              <span
                className={cn(
                  "mt-2 px-1 text-center text-[11px] sm:text-xs leading-snug",
                  isActive
                    ? "font-semibold text-ink"
                    : isDone
                      ? "font-medium text-[#15803d]"
                      : "font-medium text-muted"
                )}
              >
                {step.label}
              </span>
            </div>
          );
        })}
      </div>
    </div>
  );
}
