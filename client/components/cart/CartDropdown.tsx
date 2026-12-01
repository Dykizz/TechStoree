"use client";

import Link from "next/link";
import { useRouter } from "next/navigation";
import { useCart } from "@/lib/context/CartContext";
import { formatPrice } from "@/lib/products-client";
import CartItemRow from "@/components/cart/CartItemRow";
import { ArrowRightIcon } from "@/components/ui/icons";
import { cn } from "@/lib/utils";

interface CartDropdownProps {
  align?: "left" | "right";
  onClose?: () => void;
}

export default function CartDropdown({
  align = "right",
  onClose,
}: CartDropdownProps) {
  const router = useRouter();
  const {
    items,
    totalItems,
    selectedBackendIds,
    selectedCount,
    selectedSubtotal,
    allSelected,
    someSelected,
    isItemSelected,
    toggleItemSelection,
    toggleSelectAll,
    removeItem,
    updateQuantity,
    busy,
  } = useCart();

  const orderedItems = [...items].reverse();

  const handleCheckoutSelected = () => {
    if (selectedBackendIds.length === 0) return;
    onClose?.();
    if (allSelected) {
      router.push("/checkout");
    } else {
      router.push(
        `/checkout?cartItemIds=${encodeURIComponent(selectedBackendIds.join(","))}`
      );
    }
  };

  return (
    <div
      className={cn(
        "absolute top-[calc(100%+12px)] w-[410px] max-w-[calc(100vw-24px)] bg-white rounded-2xl shadow-[0_18px_44px_-8px_rgba(0,0,0,0.16),0_4px_12px_rgba(0,0,0,0.05)] border border-black/[0.08] z-[1000] flex flex-col text-ink text-left animate-slideDown after:content-[''] after:absolute after:-top-4 after:left-0 after:right-0 after:h-4 after:bg-transparent after:z-[1]",
        align === "left"
          ? "-left-5 before:content-[''] before:absolute before:-top-1.5 before:left-9 before:w-3 before:h-3 before:bg-[#fafafa] before:rotate-45 before:border-t before:border-l before:border-black/[0.08] before:z-[2]"
          : "right-0 before:content-[''] before:absolute before:-top-1.5 before:right-7 before:w-3 before:h-3 before:bg-[#fafafa] before:rotate-45 before:border-t before:border-l before:border-black/[0.08] before:z-[2]"
      )}
      role="dialog"
      aria-label="Xem trước giỏ hàng"
    >
      <div className="py-3 px-4 bg-[#fafafa] border-b border-gray-100 rounded-t-2xl flex items-center justify-between gap-2 relative z-[3]">
        <div className="text-[0.9rem] font-semibold text-ink flex items-center gap-2.5">
          {items.length > 0 && (
            <input
              type="checkbox"
              checked={allSelected}
              ref={(el) => {
                if (el) el.indeterminate = someSelected;
              }}
              onChange={toggleSelectAll}
              aria-label="Chọn tất cả sản phẩm trong giỏ"
              title="Chọn tất cả"
              className="w-4 h-4 rounded accent-brand cursor-pointer shrink-0"
            />
          )}
          <span>Giỏ hàng</span>
          {totalItems > 0 && (
            <span className="bg-brand text-white text-[0.72rem] font-bold px-1.75 rounded-full min-w-[20px] h-5 inline-flex items-center justify-center tabular-nums">
              {totalItems}
            </span>
          )}
        </div>
        {totalItems > 0 && (
          <Link
            href="/cart"
            className="inline-flex items-center gap-1 text-[0.8rem] text-muted no-underline font-medium transition-colors hover:text-brand"
            onClick={onClose}
          >
            <span>Xem chi tiết</span>
            <ArrowRightIcon className="w-3.5 h-3.5 shrink-0" />
          </Link>
        )}
      </div>

      <div className="max-h-[320px] overflow-y-auto overscroll-contain [scrollbar-width:thin]">
        {items.length === 0 ? (
          <div className="py-9 px-5 text-center flex flex-col items-center justify-center gap-3">
            <svg
              className="w-11 h-11 text-[#c4c4c8]"
              viewBox="0 0 24 24"
              fill="none"
              stroke="currentColor"
              strokeWidth="1.5"
              strokeLinecap="round"
              strokeLinejoin="round"
              aria-hidden="true"
            >
              <circle cx="8" cy="21" r="1" />
              <circle cx="19" cy="21" r="1" />
              <path d="M2.05 2.05h2l2.66 12.42a2 2 0 0 0 2 1.58h9.78a2 2 0 0 0 1.95-1.57l1.65-7.43H5.12" />
            </svg>
            <p className="text-[0.95rem] font-semibold text-ink m-0">
              Giỏ hàng đang trống
            </p>
            <p className="text-[0.82rem] text-muted m-0 max-w-[240px] leading-snug">
              Chưa có sản phẩm nào được chọn. Hãy khám phá sản phẩm công nghệ tinh tuyển!
            </p>
            <Link
              href="/products"
              className="mt-1 text-[0.82rem] font-semibold text-white bg-brand py-2 px-4 rounded-xl no-underline transition-colors hover:bg-brand-hover"
              onClick={onClose}
            >
              Khám phá sản phẩm
            </Link>
          </div>
        ) : (
          <ul className="list-none m-0 px-4">
            {orderedItems.map((item) => {
              const bid = Number(item.backendCartItemId);
              return (
                <CartItemRow
                  key={item.cartItemId}
                  item={item}
                  selectable={Number.isSafeInteger(bid) && bid > 0}
                  selected={isItemSelected(item.backendCartItemId)}
                  onToggleSelect={() => {
                    if (Number.isSafeInteger(bid) && bid > 0) {
                      toggleItemSelection(bid);
                    }
                  }}
                  onRemove={() => removeItem(item.cartItemId)}
                  onUpdateQty={(newQty) =>
                    updateQuantity(item.cartItemId, newQty)
                  }
                  busy={busy}
                  onClose={onClose}
                />
              );
            })}
          </ul>
        )}
      </div>

      {items.length > 0 && (
        <div className="p-4 bg-[#fafafa] border-t border-gray-100 rounded-b-2xl">
          <div className="flex justify-between items-baseline mb-3.5">
            <span className="text-[0.84rem] text-muted font-medium">
              Tạm tính ({selectedCount} sản phẩm)
            </span>
            <span className="text-[1.1rem] font-bold text-ink tabular-nums">
              {formatPrice(selectedSubtotal)}
            </span>
          </div>

          <div className="grid grid-cols-2 gap-2.5">
            <Link
              href="/cart"
              className="py-2.5 px-3 rounded-xl border border-[#e5e5e7] bg-white text-ink text-[0.84rem] font-semibold text-center no-underline flex items-center justify-center transition-colors hover:bg-[#f5f5f7] hover:border-[#d4d4d8]"
              onClick={onClose}
            >
              Xem giỏ hàng
            </Link>
            <button
              type="button"
              disabled={busy || selectedBackendIds.length === 0}
              onClick={handleCheckoutSelected}
              className="py-2.5 px-3 rounded-xl border border-brand bg-brand text-white text-[0.84rem] font-semibold text-center flex items-center justify-center gap-1.5 transition-colors cursor-pointer hover:enabled:bg-brand-hover hover:enabled:border-brand-hover disabled:bg-neutral-200 disabled:border-neutral-200 disabled:text-neutral-400 disabled:cursor-not-allowed"
            >
              <span>
                {selectedBackendIds.length === 0
                  ? "Chọn sản phẩm"
                  : `Mua ngay (${selectedCount})`}
              </span>
              {selectedBackendIds.length > 0 && (
                <svg
                  width="14"
                  height="14"
                  viewBox="0 0 24 24"
                  fill="none"
                  stroke="currentColor"
                  strokeWidth="2.4"
                  strokeLinecap="round"
                  strokeLinejoin="round"
                  aria-hidden="true"
                >
                  <line x1="5" y1="12" x2="19" y2="12" />
                  <polyline points="12 5 19 12 12 19" />
                </svg>
              )}
            </button>
          </div>

          <p className="text-[0.74rem] text-muted text-center mt-2.5">
            Tick chọn sản phẩm muốn thanh toán trực tiếp
          </p>
        </div>
      )}
    </div>
  );
}
