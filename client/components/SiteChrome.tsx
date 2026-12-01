"use client";

import Link from "next/link";
import { useEffect } from "react";
import { useCart } from "@/lib/context/CartContext";
import { usePathname } from "next/navigation";
import Header from "./header/Header";
import Footer from "./footer/Footer";
import { ArrowRightIcon } from "./ui/icons";

export default function SiteChrome({
  children,
}: {
  children: React.ReactNode;
}) {
  const pathname = usePathname();
  const { error, dismissError } = useCart();
  const authPage = pathname === "/login" || pathname === "/register";

  useEffect(() => {
    if (!error) return;
    const timer = window.setTimeout(() => {
      dismissError();
    }, 5000);
    return () => window.clearTimeout(timer);
  }, [error, dismissError]);

  return (
    <>
      {!authPage && <Header />}

      {!authPage && error && (
        <div
          role="alert"
          aria-live="assertive"
          className="fixed top-[84px] right-6 max-md:top-[72px] max-md:right-4 max-md:left-4 z-[120] w-full max-w-[400px] max-md:max-w-none bg-white border border-[#f5c2c7] rounded-2xl shadow-[0_14px_36px_rgba(0,0,0,0.12)] p-4 flex items-start gap-3 animate-[popoverFadeIn_0.2s_ease-out]"
        >
          <span
            className="w-9 h-9 rounded-xl bg-[#fff5f5] text-brand flex items-center justify-center shrink-0"
            aria-hidden="true"
          >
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
          </span>

          <div className="min-w-0 flex-1">
            <p className="text-[0.86rem] font-medium text-ink leading-snug">
              {error}
            </p>
            {pathname !== "/cart" && (
              <Link
                href="/cart"
                onClick={dismissError}
                className="inline-flex items-center gap-1 mt-1.5 text-[0.78rem] font-semibold text-brand no-underline hover:underline"
              >
                <span>Xem giỏ hàng</span>
                <ArrowRightIcon className="w-3.5 h-3.5 shrink-0" />
              </Link>
            )}
          </div>

          <button
            type="button"
            onClick={dismissError}
            aria-label="Đóng thông báo"
            className="w-7 h-7 rounded-full bg-[#f5f5f7] border-none text-muted hover:text-ink hover:bg-[#e5e5e7] flex items-center justify-center shrink-0 cursor-pointer transition-colors text-xs"
          >
            ✕
          </button>
        </div>
      )}

      {children}
      {!authPage && <Footer />}
    </>
  );
}
