"use client";

import Image from "next/image";
import Link from "next/link";
import { useCallback, useEffect, useState } from "react";
import { ArrowRightIcon, ArrowUpRightIcon } from "@/components/ui/icons";
import { cn } from "@/lib/utils";

const ROTATION_MS = 5_000;
const TRANSITION_MS = 800;
const slides = [
  {
    name: "iPhone 18 Pro",
    eyebrow: "Dòng Pro mới",
    headline: "iPhone 18 Pro.",
    subheadline: "Khung titan nhẹ, zoom quang học sắc nét.",
    description:
      "Chip A-series thế hệ mới xử lý mượt mà cả ngày, màn hình 120Hz sáng rõ ngoài trời.",
    ctaLabel: "Xem iPhone 18 Pro",
    image: "/images/showcase-iphone-18-pro-lettering.png",
    theme: "pro",
    href: "/products?search=iPhone",
  },
  {
    name: "iPhone Duo",
    eyebrow: "Hai kích thước màn hình",
    headline: "iPhone 18 & 18 Plus.",
    subheadline: "Màu sắc mới, pin dùng trọn ngày dài.",
    description:
      "Lựa chọn gọn nhẹ vừa tay hoặc màn hình lớn cho giải trí, quay chụp ổn định mọi lúc.",
    ctaLabel: "Chọn phiên bản",
    image: "/images/showcase-iphone-duo.png",
    theme: "duo",
    href: "/products?search=iPhone",
  },
  {
    name: "AirPods Pro 3",
    eyebrow: "Âm thanh không dây",
    headline: "AirPods Pro 3.",
    subheadline: "Chống ồn chủ động, đeo êm suốt nhiều giờ.",
    description:
      "Lọc tạp âm môi trường chính xác, tự động chuyển đổi giữa laptop và điện thoại.",
    ctaLabel: "Khám phá AirPods",
    image: "/images/showcase-airpods-pro-3.png",
    theme: "airpods",
    href: "/products?search=AirPods",
  },
  {
    name: "Galaxy Z Fold8",
    eyebrow: "Điện thoại gập thế hệ mới",
    headline: "Galaxy Z Fold8.",
    subheadline: "Mở rộng màn hình làm việc ngay trên tay.",
    description:
      "Đa nhiệm hai cửa sổ mượt mà, bản lề gập phẳng gọn gàng khi mang theo bên mình.",
    ctaLabel: "Xem Galaxy Z Fold8",
    image: "/images/showcase-galaxy-z-fold8.png",
    theme: "galaxy",
    href: "/products?search=Galaxy",
  },
] as const;

const themeVars: Record<string, Record<string, string>> = {
  pro: {
    "--canvas": "#000",
    "--foreground": "#f5f5f7",
    "--muted": "#b8b8bf",
    "--accent": "#ff7d88",
  },
  duo: {
    "--canvas": "#f6f5f8",
    "--foreground": "#1d1d1f",
    "--muted": "#64646b",
    "--accent": "#ba2030",
  },
  airpods: {
    "--canvas": "#fdfdfb",
    "--foreground": "#1d1d1f",
    "--muted": "#64646b",
    "--accent": "#ba2030",
  },
  galaxy: {
    "--canvas": "#514971",
    "--foreground": "#f5f5f7",
    "--muted": "#e0daef",
    "--accent": "#ffadb5",
  },
};

export default function HomeHero() {
  const [frame, setFrame] = useState({
    active: 0,
    previous: null as number | null,
  });
  const [ready, setReady] = useState<boolean[]>(slides.map(() => false));
  const [focused, setFocused] = useState(false);
  const [hovered, setHovered] = useState(false);
  const [hidden, setHidden] = useState(false);
  const [reducedMotion, setReducedMotion] = useState(false);

  useEffect(() => {
    const preference = window.matchMedia("(prefers-reduced-motion: reduce)");
    const updateMotion = () => setReducedMotion(preference.matches);
    const updateVisibility = () => setHidden(document.hidden);
    updateMotion();
    updateVisibility();
    preference.addEventListener("change", updateMotion);
    document.addEventListener("visibilitychange", updateVisibility);
    return () => {
      preference.removeEventListener("change", updateMotion);
      document.removeEventListener("visibilitychange", updateVisibility);
    };
  }, []);

  const advance = useCallback(
    (direction: number) => {
      setFrame((current) => {
        if (current.previous !== null) return current;
        for (let step = 1; step < slides.length; step++) {
          const next =
            (current.active + direction * step + slides.length) % slides.length;
          if (ready[next]) {
            return {
              active: next,
              previous: reducedMotion ? null : current.active,
            };
          }
        }
        // Fallback nếu ảnh chưa tải xong nhưng người dùng bấm chuyển thủ công
        const nextIndex =
          (current.active + direction + slides.length) % slides.length;
        return {
          active: nextIndex,
          previous: reducedMotion ? null : current.active,
        };
      });
    },
    [ready, reducedMotion]
  );

  const goToSlide = useCallback(
    (targetIndex: number) => {
      setFrame((current) => {
        if (current.active === targetIndex || current.previous !== null) {
          return current;
        }
        return {
          active: targetIndex,
          previous: reducedMotion ? null : current.active,
        };
      });
    },
    [reducedMotion]
  );

  useEffect(() => {
    if (focused || hovered || hidden || reducedMotion) return;
    const timer = window.setInterval(() => advance(1), ROTATION_MS);
    return () => window.clearInterval(timer);
  }, [advance, focused, hovered, hidden, reducedMotion]);

  useEffect(() => {
    if (frame.previous === null) return;
    const timer = window.setTimeout(() => {
      setFrame((current) => ({ ...current, previous: null }));
    }, TRANSITION_MS);
    return () => window.clearTimeout(timer);
  }, [frame.active, frame.previous]);

  const currentSlide = slides[frame.active] ?? slides[0];
  const isLightSlide =
    currentSlide.theme === "duo" || currentSlide.theme === "airpods";

  return (
    <section
      className="relative isolate overflow-hidden h-[calc(100svh-69px)] min-h-[480px] max-md:h-[calc(100svh-61px)] max-md:min-h-[540px] bg-black"
      aria-label="Bộ sưu tập công nghệ TechStoree"
      aria-roledescription="trình chiếu"
      onMouseEnter={() => setHovered(true)}
      onMouseLeave={() => setHovered(false)}
      onFocusCapture={() => setFocused(true)}
      onBlurCapture={(event) => {
        if (!event.currentTarget.contains(event.relatedTarget)) setFocused(false);
      }}
    >
      {slides.map((slide, index) => {
        const active = frame.active === index;
        const outgoing = frame.previous === index;
        const isGalaxy = slide.theme === "galaxy";
        const TitleTag = active ? "h1" : "p";

        return (
          <div
            key={slide.name}
            style={themeVars[slide.theme] as React.CSSProperties}
            className={cn(
              "absolute inset-0 invisible pointer-events-none bg-[var(--canvas)] text-[var(--foreground)]",
              active && "!visible !pointer-events-auto z-10",
              outgoing && "!visible z-0",
              active &&
                frame.previous !== null &&
                "animate-reveal motion-reduce:animate-none"
            )}
            aria-hidden={!active}
            inert={!active}
            role="group"
            aria-roledescription="ảnh trình chiếu"
            aria-label={`${index + 1} / ${slides.length}: ${slide.name}`}
          >
            <div
              className={cn(
                "absolute inset-[4%_-4%_0_30%] 2xl:inset-[4%_2%_0_36%] max-md:inset-[auto_0_64px] max-md:h-[40%]",
                isGalaxy
                  ? "[mask-image:linear-gradient(to_right,transparent,#000_22%),linear-gradient(to_bottom,transparent,#000_12%,#000_88%,transparent)] [mask-composite:intersect] max-md:[mask-image:linear-gradient(to_bottom,transparent,#000_12%,#000_88%,transparent)]"
                  : "[mask-image:linear-gradient(to_right,transparent,#000_18%)] max-md:[mask-image:none]"
              )}
            >
              <Image
                src={slide.image}
                alt=""
                fill
                className="object-contain [object-position:center_65%] max-md:object-center"
                sizes="(max-width: 768px) 100vw, 75vw"
                loading="eager"
                fetchPriority={index === 0 ? "high" : "auto"}
                onLoad={async (event) => {
                  const image = event.currentTarget;
                  try {
                    await image.decode();
                  } catch {
                    /* onLoad already confirms a usable image. */
                  }
                  setReady((current) =>
                    current.map((value, i) => (i === index ? true : value))
                  );
                }}
              />
            </div>

            <div className="absolute inset-0 pointer-events-none bg-[linear-gradient(90deg,var(--canvas)_0%,color-mix(in_srgb,var(--canvas)_94%,transparent)_26%,color-mix(in_srgb,var(--canvas)_68%,transparent)_44%,transparent_66%)] max-md:bg-[linear-gradient(to_bottom,var(--canvas)_0%,var(--canvas)_46%,transparent_66%)]" />

            <div className="relative max-w-[1280px] h-full mx-auto px-6 max-md:px-4 pt-12 pb-20 max-md:pt-8 max-md:pb-64 flex items-center max-md:items-start">
              <div className="max-w-lg w-1/2 max-lg:w-3/5 max-md:w-full">
                <p className="text-[var(--accent)] text-xs font-semibold tracking-wide">
                  {slide.eyebrow}
                </p>
                <TitleTag className="mt-3 mb-4 max-md:mt-2.5 max-md:mb-3 text-3xl sm:text-4xl lg:text-5xl font-semibold tracking-tight leading-tight [text-wrap:balance]">
                  {slide.headline}
                  <br />
                  <span className="text-[var(--muted)]">
                    {slide.subheadline}
                  </span>
                </TitleTag>
                <p className="max-w-md text-[var(--muted)] text-sm sm:text-base leading-relaxed">
                  {slide.description}
                </p>
                <div className="flex flex-wrap gap-4 items-center mt-6">
                  <Link
                    href={slide.href}
                    className="inline-flex items-center gap-2 px-5 py-3 rounded-lg bg-[var(--foreground)] text-[var(--canvas)] text-sm font-semibold no-underline transition-colors duration-200 hover:bg-brand hover:text-white motion-reduce:transition-none focus-visible:outline-2 focus-visible:outline-brand focus-visible:outline-offset-4"
                  >
                    <span>{slide.ctaLabel}</span>
                    <ArrowUpRightIcon className="w-4 h-4 shrink-0" />
                  </Link>
                  <Link
                    href="/products?onSale=true"
                    className="inline-flex items-center gap-1.5 text-[var(--foreground)] no-underline text-sm font-semibold hover:underline hover:underline-offset-4 focus-visible:outline-2 focus-visible:outline-brand focus-visible:outline-offset-4"
                  >
                    <span>Xem ưu đãi hiện có</span>
                    <ArrowRightIcon className="w-4 h-4 shrink-0" />
                  </Link>
                </div>
              </div>

              <Link
                href={slide.href}
                className="absolute right-6 max-md:right-4 bottom-6 max-md:bottom-5 grid gap-0.5 text-sm font-semibold text-right text-[var(--foreground)] no-underline hover:underline"
              >
                <span>{slide.name}</span>
                <span className="inline-flex items-center justify-end gap-1 text-[var(--muted)] text-xs font-normal tracking-wide">
                  <span>Tìm dòng sản phẩm này</span>
                  <ArrowUpRightIcon className="w-3.5 h-3.5 shrink-0" />
                </span>
              </Link>
            </div>
          </div>
        );
      })}

      {/* BỘ ĐIỀU KHIỂN SLIDE (PREV / DOTS / NEXT) */}
      <div className="pointer-events-none absolute inset-x-0 bottom-5 z-20">
        <div className="max-w-[1280px] mx-auto px-6 max-md:px-4 flex items-center">
          <div
            className={cn(
              "pointer-events-auto inline-flex items-center gap-2 px-2.5 py-1.5 rounded-full backdrop-blur-md border transition-colors",
              isLightSlide
                ? "bg-white/75 border-black/10 text-ink shadow-sm"
                : "bg-black/45 border-white/15 text-white"
            )}
          >
            <button
              type="button"
              onClick={() => advance(-1)}
              aria-label="Slide trước"
              className="w-6 h-6 rounded-full bg-transparent border-none text-current flex items-center justify-center cursor-pointer opacity-80 hover:opacity-100 transition-opacity"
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
                aria-hidden="true"
              >
                <path d="m15 18-6-6 6-6" />
              </svg>
            </button>

            <div
              className="flex items-center gap-1.5"
              role="tablist"
              aria-label="Chọn slide nổi bật"
            >
              {slides.map((slide, idx) => {
                const isActive = frame.active === idx;
                return (
                  <button
                    key={slide.name}
                    type="button"
                    role="tab"
                    aria-selected={isActive}
                    aria-label={`Xem ${slide.name}`}
                    onClick={() => goToSlide(idx)}
                    className={cn(
                      "h-1.5 rounded-full border-none cursor-pointer transition-all duration-200 p-0",
                      isActive
                        ? "w-5 bg-brand"
                        : isLightSlide
                          ? "w-1.5 bg-black/25 hover:bg-black/45"
                          : "w-1.5 bg-white/35 hover:bg-white/65"
                    )}
                  />
                );
              })}
            </div>

            <button
              type="button"
              onClick={() => advance(1)}
              aria-label="Slide tiếp theo"
              className="w-6 h-6 rounded-full bg-transparent border-none text-current flex items-center justify-center cursor-pointer opacity-80 hover:opacity-100 transition-opacity"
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
                aria-hidden="true"
              >
                <path d="m9 18 6-6-6-6" />
              </svg>
            </button>
          </div>
        </div>
      </div>
    </section>
  );
}
