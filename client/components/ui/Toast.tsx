"use client";

import Link from "next/link";
import { useCallback, useEffect, useRef, useState } from "react";
import { ArrowRightIcon, CheckIcon } from "./icons";

export type ToastType = "success" | "error" | "info";

export interface ToastInput {
  type?: ToastType;
  message: string;
  actionLabel?: string;
  actionHref?: string;
  duration?: number;
}

export interface ToastItem extends ToastInput {
  id: number;
  type: ToastType;
}

const DEFAULT_DURATION_MS = 4000;
const MAX_VISIBLE_TOASTS = 3;

export function useToast() {
  const [toasts, setToasts] = useState<ToastItem[]>([]);
  const nextIdRef = useRef(1);
  const timersRef = useRef<Map<number, number>>(new Map());

  const dismissToast = useCallback((id: number) => {
    const timer = timersRef.current.get(id);
    if (timer !== undefined) {
      window.clearTimeout(timer);
      timersRef.current.delete(id);
    }
    setToasts((prev) => prev.filter((item) => item.id !== id));
  }, []);

  const showToast = useCallback(
    ({
      type = "info",
      message,
      actionLabel,
      actionHref,
      duration = DEFAULT_DURATION_MS,
    }: ToastInput) => {
      if (!message) return;
      const id = nextIdRef.current++;
      const nextToast: ToastItem = {
        id,
        type,
        message,
        actionLabel,
        actionHref,
        duration,
      };

      setToasts((prev) => {
        const merged = [...prev, nextToast];
        if (merged.length <= MAX_VISIBLE_TOASTS) return merged;
        const dropped = merged.slice(0, merged.length - MAX_VISIBLE_TOASTS);
        for (const item of dropped) {
          const oldTimer = timersRef.current.get(item.id);
          if (oldTimer !== undefined) {
            window.clearTimeout(oldTimer);
            timersRef.current.delete(item.id);
          }
        }
        return merged.slice(-MAX_VISIBLE_TOASTS);
      });

      if (duration > 0 && typeof window !== "undefined") {
        const timer = window.setTimeout(() => {
          timersRef.current.delete(id);
          setToasts((prev) => prev.filter((item) => item.id !== id));
        }, duration);
        timersRef.current.set(id, timer);
      }
    },
    []
  );

  useEffect(() => {
    const timers = timersRef.current;
    return () => {
      timers.forEach((timer) => window.clearTimeout(timer));
      timers.clear();
    };
  }, []);

  return { toasts, showToast, dismissToast };
}

const TOAST_STYLES: Record<
  ToastType,
  { border: string; badge: string }
> = {
  success: {
    border: "border-[#bbf7d0]",
    badge: "bg-[#ecfdf5] text-[#16a34a]",
  },
  error: {
    border: "border-[#f5c2c7]",
    badge: "bg-[#fff5f5] text-brand",
  },
  info: {
    border: "border-[#e5e7eb]",
    badge: "bg-[#f3f4f6] text-[#111827]",
  },
};

export function ToastContainer({
  toasts,
  onDismiss,
}: {
  toasts: ToastItem[];
  onDismiss: (id: number) => void;
}) {
  if (toasts.length === 0) return null;

  return (
    <div className="fixed top-[74px] right-6 max-md:top-[66px] max-md:right-4 max-md:left-4 z-[120] flex flex-col gap-2.5 w-full max-w-[400px] max-md:max-w-none pointer-events-none">
      {toasts.map((toast) => {
        const style = TOAST_STYLES[toast.type];
        const isError = toast.type === "error";

        return (
          <div
            key={toast.id}
            role={isError ? "alert" : "status"}
            aria-live={isError ? "assertive" : "polite"}
            className={`pointer-events-auto bg-white border ${style.border} rounded-2xl shadow-[0_14px_36px_rgba(0,0,0,0.12)] p-4 flex items-start gap-3 animate-[popoverFadeIn_0.2s_ease-out]`}
          >
            <span
              className={`w-9 h-9 rounded-xl ${style.badge} flex items-center justify-center shrink-0`}
              aria-hidden="true"
            >
              {toast.type === "error" ? (
                <svg
                  width="18"
                  height="18"
                  viewBox="0 0 24 24"
                  fill="none"
                  stroke="currentColor"
                  strokeWidth="2.1"
                  strokeLinecap="round"
                  strokeLinejoin="round"
                >
                  <circle cx="12" cy="12" r="10" />
                  <line x1="12" y1="8" x2="12" y2="12" />
                  <line x1="12" y1="16" x2="12.01" y2="16" />
                </svg>
              ) : toast.type === "success" ? (
                <CheckIcon className="w-[18px] h-[18px]" />
              ) : (
                <svg
                  width="18"
                  height="18"
                  viewBox="0 0 24 24"
                  fill="none"
                  stroke="currentColor"
                  strokeWidth="2.1"
                  strokeLinecap="round"
                  strokeLinejoin="round"
                >
                  <circle cx="12" cy="12" r="10" />
                  <line x1="12" y1="16" x2="12" y2="12" />
                  <line x1="12" y1="8" x2="12.01" y2="8" />
                </svg>
              )}
            </span>

            <div className="min-w-0 flex-1 pt-0.5">
              <p className="text-[0.86rem] font-medium text-ink leading-snug m-0">
                {toast.message}
              </p>
              {toast.actionLabel && toast.actionHref && (
                <Link
                  href={toast.actionHref}
                  onClick={() => onDismiss(toast.id)}
                  className="inline-flex items-center gap-1 mt-1.5 text-[0.78rem] font-semibold text-brand no-underline hover:underline"
                >
                  <span>{toast.actionLabel}</span>
                  <ArrowRightIcon className="w-3.5 h-3.5 shrink-0" />
                </Link>
              )}
            </div>

            <button
              type="button"
              onClick={() => onDismiss(toast.id)}
              aria-label="Đóng thông báo"
              className="w-7 h-7 rounded-full bg-[#f5f5f7] border-none text-muted hover:text-ink hover:bg-[#e5e5e7] flex items-center justify-center shrink-0 cursor-pointer transition-colors text-xs"
            >
              ✕
            </button>
          </div>
        );
      })}
    </div>
  );
}
