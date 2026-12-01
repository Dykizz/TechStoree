"use client";

import Image from "next/image";
import Link from "next/link";
import { useRouter } from "next/navigation";
import { useMemo } from "react";
import { useCart } from "@/lib/context/CartContext";
import { ArrowLeftIcon } from "@/components/ui/icons";
import QuantityInput from "@/components/ui/QuantityInput";
import { formatPrice } from "@/lib/products-client";
import { cn } from "@/lib/utils";

export default function CartPage() {
  const router = useRouter();
  const {
    items,
    totalItems,
    busy,
    error: cartError,
    selectedBackendIds,
    selectedCount: selectedQtyTotal,
    selectedSubtotal,
    allSelected,
    someSelected,
    isItemSelected,
    toggleItemSelection,
    toggleSelectAll,
    updateQuantity,
    removeItem,
    clearCart,
  } = useCart();

  const selectableCount = useMemo(
    () =>
      items.filter((it) => {
        const bid = Number(it.backendCartItemId);
        return Number.isSafeInteger(bid) && bid > 0;
      }).length,
    [items]
  );

  const handleProceedToCheckout = () => {
    if (selectedBackendIds.length === 0) return;

    if (allSelected) {
      router.push("/checkout");
      return;
    }

    const params = new URLSearchParams({
      cartItemIds: selectedBackendIds.join(","),
    });
    router.push(`/checkout?${params.toString()}`);
  };

  if (items.length === 0) {
    return (
      <main className="min-h-[calc(100vh-68px)] bg-[#fbfbfb] py-10 px-6 pb-20">
        <div className="max-w-[1200px] mx-auto">
          <div className="bg-white border border-[#ebebeb] rounded-xl py-20 px-6 text-center flex flex-col items-center gap-4">
            <svg
              className="w-16 h-16 text-[#cccccc]"
              viewBox="0 0 24 24"
              fill="none"
              stroke="currentColor"
              strokeWidth="1.5"
            >
              <circle cx="8" cy="21" r="1" />
              <circle cx="19" cy="21" r="1" />
              <path d="M2.05 2.05h2l2.66 12.42a2 2 0 0 0 2 1.58h9.78a2 2 0 0 0 1.95-1.57l1.65-7.43H5.12" />
            </svg>
            <h1 className="text-[1.4rem] font-semibold text-[#111111]">
              Giỏ hàng của bạn đang trống
            </h1>
            <p className="text-[#777777] max-w-[440px] text-[0.95rem]">
              Chưa có sản phẩm nào trong giỏ hàng. Hãy khám phá danh mục sản phẩm công nghệ tinh tuyển của chúng tôi để chọn món đồ yêu thích.
            </p>
            <Link
              href="/products"
              className="bg-[#111111] text-white no-underline py-3.5 px-7 rounded-md text-[0.95rem] font-medium transition-colors hover:bg-brand mt-2"
            >
              Khám phá sản phẩm ngay
            </Link>
          </div>
        </div>
      </main>
    );
  }

  return (
    <main className="min-h-[calc(100vh-68px)] bg-[#fbfbfb] py-10 px-6 pb-20">
      <div className="max-w-[1200px] mx-auto">
        <div className="mb-8">
          <h1 className="font-inherit text-[2.2rem] font-bold text-[#111111] mb-2">
            Giỏ Hàng Mua Sắm
          </h1>
          <p className="text-muted text-[0.95rem]">
            Bạn đang có <strong>{totalItems}</strong> sản phẩm trong giỏ hàng
            {selectedQtyTotal > 0 && (
              <>
                {" "}
                · Đang chọn <strong>{selectedQtyTotal}</strong> sản phẩm để thanh toán
              </>
            )}
            .
          </p>
        </div>

        <div className="grid grid-cols-[1fr_380px] gap-9 items-start max-[960px]:grid-cols-1">
          <section
            className="bg-white border border-[#ebebeb] rounded-xl p-6"
            aria-label="Danh sách sản phẩm"
          >
            {/* Thanh chọn tất cả trên Mobile */}
            <div className="hidden max-[960px]:flex items-center justify-between pb-4 mb-2 border-b border-[#eeeeee]">
              <label className="inline-flex items-center gap-2.5 text-sm font-semibold text-ink cursor-pointer select-none">
                <input
                  type="checkbox"
                  checked={allSelected}
                  ref={(el) => {
                    if (el) el.indeterminate = someSelected;
                  }}
                  onChange={toggleSelectAll}
                  className="w-4 h-4 rounded accent-brand cursor-pointer"
                />
                <span>
                  Chọn tất cả ({selectedBackendIds.length}/{selectableCount})
                </span>
              </label>
            </div>

            {/* Header bảng trên Desktop */}
            <div className="grid grid-cols-[auto_2fr_1fr_1fr_1fr_auto] gap-4 items-center pb-4 border-b border-[#eeeeee] text-[0.8rem] font-semibold text-[#888888] uppercase tracking-[0.05em] max-[960px]:hidden">
              <label className="inline-flex items-center cursor-pointer" title="Chọn tất cả sản phẩm">
                <input
                  type="checkbox"
                  checked={allSelected}
                  ref={(el) => {
                    if (el) el.indeterminate = someSelected;
                  }}
                  onChange={toggleSelectAll}
                  aria-label="Chọn tất cả sản phẩm"
                  className="w-4 h-4 rounded accent-brand cursor-pointer"
                />
              </label>
              <span>Sản phẩm</span>
              <span>Đơn giá</span>
              <span>Số lượng</span>
              <span>Thành tiền</span>
              <span aria-hidden="true" />
            </div>

            {items.map((item) => {
              const bid = Number(item.backendCartItemId);
              const isSelected = isItemSelected(item.backendCartItemId);

              return (
                <div
                  key={item.cartItemId}
                  className={cn(
                    "grid grid-cols-[auto_2fr_1fr_1fr_1fr_auto] gap-4 items-center py-5 border-b border-[#f2f2f2] last:border-b-0 transition-opacity max-[960px]:grid-cols-1 max-[960px]:gap-3",
                    !isSelected && "opacity-65"
                  )}
                >
                  <div className="flex items-center max-[960px]:justify-between">
                    <input
                      type="checkbox"
                      checked={isSelected}
                      disabled={!Number.isSafeInteger(bid) || bid <= 0}
                      onChange={() => {
                        if (Number.isSafeInteger(bid) && bid > 0) {
                          toggleItemSelection(bid);
                        }
                      }}
                      aria-label={`Chọn ${item.productName}`}
                      className="w-4 h-4 rounded accent-brand cursor-pointer"
                    />
                    <span className="hidden max-[960px]:inline text-xs text-muted">
                      {isSelected ? "Đã chọn thanh toán" : "Chưa chọn"}
                    </span>
                  </div>

                  <div className="flex items-center gap-4">
                    <div className="w-[72px] h-[72px] bg-[#f7f7f7] rounded-lg overflow-hidden relative shrink-0 border border-[#eeeeee]">
                      {item.imageUrl ? (
                        <Image
                          src={item.imageUrl}
                          alt={item.productName}
                          fill
                          className="object-cover"
                          sizes="72px"
                        />
                      ) : (
                        <div className="w-full h-full bg-[#f7f7f7]" />
                      )}
                    </div>
                    <div className="flex flex-col gap-1">
                      <Link
                        href={`/products/${item.productId}`}
                        className="text-[0.95rem] font-semibold text-[#111111] no-underline leading-tight hover:text-brand"
                      >
                        {item.productName}
                      </Link>
                      <span className="text-[0.82rem] text-muted">
                        {item.variantName ||
                          Object.values(item.attributes).join(" · ")}
                      </span>
                    </div>
                  </div>

                  <div className="text-[0.92rem] text-[#444444] font-medium max-[960px]:before:content-['Đơn_giá:_'] max-[960px]:before:text-[#888888]">
                    {formatPrice(item.price)}
                  </div>

                  <div>
                    <QuantityInput
                      value={item.quantity}
                      min={1}
                      max={Math.max(1, item.stockQuantity)}
                      disabled={busy}
                      commitOnBlurOnly
                      allowDecrementToZero
                      size="sm"
                      onChange={(nextQty) =>
                        updateQuantity(item.cartItemId, nextQty)
                      }
                      ariaLabel={`Số lượng ${item.productName}`}
                    />
                  </div>

                  <div className="text-base font-bold text-[#111111] max-[960px]:before:content-['Thành_tiền:_'] max-[960px]:before:text-[#888888] max-[960px]:before:text-[0.85rem] max-[960px]:before:font-normal">
                    {formatPrice(item.price * item.quantity)}
                  </div>

                  <div>
                    <button
                      type="button"
                      className="bg-transparent border-none text-[#999999] cursor-pointer p-1.5 rounded transition-colors hover:text-[#ff3b30]"
                      disabled={busy || !!cartError}
                      onClick={() => removeItem(item.cartItemId)}
                      aria-label={`Xóa ${item.productName}`}
                    >
                      <svg
                        width="18"
                        height="18"
                        viewBox="0 0 24 24"
                        fill="none"
                        stroke="currentColor"
                        strokeWidth="2"
                      >
                        <path d="M3 6h18" />
                        <path d="M19 6v14c0 1-1 2-2 2H7c-1 0-2-1-2-2V6" />
                        <path d="M8 6V4c0-1 1-2 2-2h4c1 0 2 1 2 2v2" />
                      </svg>
                    </button>
                  </div>
                </div>
              );
            })}

            <div className="flex justify-between items-center mt-6 pt-5 border-t border-[#eeeeee] flex-wrap gap-3">
              <Link
                href="/products"
                className="text-[#555555] no-underline text-[0.9rem] font-medium inline-flex items-center gap-1.5 hover:text-[#111111]"
              >
                <ArrowLeftIcon className="w-4 h-4 shrink-0" />
                <span>Tiếp tục mua sắm</span>
              </Link>
              <button
                type="button"
                className="bg-transparent border-none text-[#888888] text-[0.88rem] cursor-pointer hover:text-[#ff3b30] hover:underline"
                disabled={busy}
                onClick={clearCart}
              >
                Xóa toàn bộ giỏ hàng
              </button>
            </div>
          </section>

          <aside
            className="bg-white border border-[#ebebeb] rounded-xl p-5 sticky top-[100px]"
            aria-label="Tóm tắt đơn hàng"
          >
            <h2 className="text-[1.08rem] font-semibold text-[#111111] mb-4">
              Tóm Tắt Đơn Hàng
            </h2>

            <div className="flex flex-col gap-3 pb-4 border-b border-[#eeeeee] mb-4">
              <div className="flex justify-between items-center text-[0.875rem] text-[#555555]">
                <span>Tổng tiền hàng ({selectedQtyTotal} sản phẩm)</span>
                <span className="tabular-nums">{formatPrice(selectedSubtotal)}</span>
              </div>
              <div className="flex justify-between items-center text-[0.875rem] text-[#555555]">
                <span>Vận chuyển tiêu chuẩn</span>
                <span className="text-muted font-medium">Chưa tính phí</span>
              </div>
            </div>

            <div className="flex justify-between items-baseline mb-4">
              <span className="text-[0.95rem] font-semibold text-[#111111]">
                Tổng thanh toán
              </span>
              <span className="text-[1.25rem] font-bold text-[#111111] tracking-[-0.02em] tabular-nums">
                {formatPrice(selectedSubtotal)}
              </span>
            </div>

            <button
              type="button"
              className="w-full bg-brand text-white border-none py-2.5 px-4 rounded-lg text-[0.9rem] font-semibold cursor-pointer transition-colors hover:enabled:bg-brand-hover disabled:bg-neutral-200 disabled:text-neutral-400 disabled:cursor-not-allowed flex items-center justify-center gap-2"
              disabled={busy || selectedBackendIds.length === 0}
              onClick={handleProceedToCheckout}
            >
              {selectedBackendIds.length === 0
                ? "Vui lòng chọn sản phẩm"
                : `Tiến hành đặt hàng (${selectedQtyTotal})`}
            </button>

            <p className="text-[0.78rem] text-muted text-center mt-2.5">
              Mã giảm giá và phí vận chuyển sẽ được chọn tại trang thanh toán.
            </p>
          </aside>
        </div>
      </div>
    </main>
  );
}
