"use client";

import { useState } from "react";
import { useRouter } from "next/navigation";
import { useProducts } from "@/hooks/queries/useProducts";
import { cn } from "@/lib/utils";
import SearchBar from "./SearchBar";

interface HomeSearchProps {
  isOpen?: boolean;
  onClose?: () => void;
}

export default function HomeSearch({
  isOpen = true,
  onClose,
}: HomeSearchProps = {}) {
  const router = useRouter();
  const [query, setQuery] = useState("");
  const { data } = useProducts({ pageSize: 100 }, isOpen);

  function search(value: string) {
    const keyword = value.trim();
    if (keyword) {
      onClose?.();
      router.push(`/products?${new URLSearchParams({ search: keyword })}`);
    }
  }

  return (
    <>
      {onClose && (
        <div
          aria-hidden="true"
          onClick={onClose}
          className={cn(
            "fixed inset-0 top-[68px] max-md:top-[60px] z-[85] bg-black/25 backdrop-blur-[2px] transition-opacity duration-200",
            isOpen
              ? "opacity-100 pointer-events-auto"
              : "opacity-0 pointer-events-none"
          )}
        />
      )}

      <section
        id="header-search-panel"
        aria-label="Tìm kiếm sản phẩm"
        aria-hidden={!isOpen}
        inert={!isOpen}
        className={cn(
          "absolute top-full left-0 right-0 z-[95] bg-white border-b border-border shadow-[0_12px_28px_rgba(0,0,0,0.06)] px-6 py-3.5 max-md:px-4 max-md:py-3 transition-all duration-200 ease-out origin-top",
          isOpen
            ? "opacity-100 translate-y-0 visible pointer-events-auto"
            : "opacity-0 -translate-y-2 invisible pointer-events-none"
        )}
      >
        <div className="mx-auto max-w-[1280px] flex justify-center">
          <form
            role="search"
            className="w-full max-w-[760px] flex items-center gap-2.5 max-sm:gap-2"
            onSubmit={(event) => {
              event.preventDefault();
              search(query);
            }}
          >
            <div className="min-w-0 flex-1">
              <SearchBar
                value={query}
                onChange={setQuery}
                onSearch={search}
                allProducts={data?.items ?? []}
                className="max-w-none"
                autoFocus={Boolean(onClose && isOpen)}
              />
            </div>

            <button
              type="submit"
              disabled={!query.trim()}
              className="shrink-0 rounded-full bg-brand px-5 py-2.5 text-sm font-semibold text-white transition-colors hover:bg-brand-hover disabled:cursor-default disabled:opacity-50 max-sm:px-3.5 cursor-pointer"
            >
              Tìm kiếm
            </button>
          </form>
        </div>
      </section>
    </>
  );
}
