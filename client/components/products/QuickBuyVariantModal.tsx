"use client";

import Image from "next/image";
import { useEffect, useState } from "react";
import VariantSelector from "@/components/products/VariantSelector";
import QuantityInput from "@/components/ui/QuantityInput";
import { ArrowRightIcon } from "@/components/ui/icons";
import { formatPrice } from "@/lib/products-client";
import type {
  ProductDetailDto,
  ProductVariantDto,
} from "@/lib/types/product";

interface QuickBuyVariantModalProps {
  product: ProductDetailDto;
  onClose: () => void;
  onConfirm: (variantId: number, quantity: number) => void;
}

export default function QuickBuyVariantModal({
  product,
  onClose,
  onConfirm,
}: QuickBuyVariantModalProps) {
  const defaultVariant =
    product.variants.find((v) => v.isActive && v.stockQuantity > 0) ||
    product.variants.find((v) => v.isActive) ||
    product.variants[0] ||
    null;

  const [selectedVariant, setSelectedVariant] =
    useState<ProductVariantDto | null>(defaultVariant);
  const [quantity, setQuantity] = useState(1);

  useEffect(() => {
    const handleKeyDown = (e: KeyboardEvent) => {
      if (e.key === "Escape") onClose();
    };
    const prevOverflow = document.body.style.overflow;
    document.body.style.overflow = "hidden";
    window.addEventListener("keydown", handleKeyDown);
    return () => {
      document.body.style.overflow = prevOverflow;
      window.removeEventListener("keydown", handleKeyDown);
    };
  }, [onClose]);

  const variantPromo =
    selectedVariant?.promotion && selectedVariant.promotion.hasPromotion
      ? selectedVariant.promotion
      : null;
  const originalPrice = selectedVariant
    ? selectedVariant.price
    : product.minPrice;
  const currentPrice =
    variantPromo && variantPromo.promotionalPrice != null
      ? variantPromo.promotionalPrice
      : originalPrice;
  const maxStock = selectedVariant?.stockQuantity ?? 0;
  const isAvailable = Boolean(
    selectedVariant && selectedVariant.isActive && maxStock > 0
  );
  const previewImage = selectedVariant?.imageUrl || product.imageUrl;

  const handleVariantChange = (next: ProductVariantDto | null) => {
    setSelectedVariant(next);
    if (next && next.stockQuantity > 0) {
      setQuantity((q) => Math.min(Math.max(1, q), next.stockQuantity));
    } else {
      setQuantity(1);
    }
  };

  return (
    <div
      className="fixed inset-0 z-[150] flex items-center justify-center p-4"
      role="dialog"
      aria-modal="true"
      aria-label={`Chọn phiên bản cho ${product.productName}`}
    >
      <div
        className="fixed inset-0 bg-black/45 backdrop-blur-[2px] animate-[fadeIn_0.18s_ease-out]"
        onClick={onClose}
        aria-hidden="true"
      />

      <div className="relative z-10 w-full max-w-[480px] bg-white rounded-2xl shadow-2xl border border-[#ebebeb] overflow-hidden animate-[popoverFadeIn_0.18s_ease-out]">
        <div className="flex items-center justify-between px-5 py-4 border-b border-[#efefef]">
          <h3 className="text-[1rem] font-bold text-ink m-0">
            Chọn phiên bản mua ngay
          </h3>
          <button
            type="button"
            onClick={onClose}
            aria-label="Đóng"
            className="w-8 h-8 rounded-full bg-[#f5f5f7] border-none text-muted hover:text-ink hover:bg-[#e5e5e7] flex items-center justify-center cursor-pointer transition-colors"
          >
            ✕
          </button>
        </div>

        <div className="p-5 flex flex-col gap-5 max-h-[75vh] overflow-y-auto">
          {/* Tóm tắt sản phẩm */}
          <div className="flex items-center gap-3.5 pb-4 border-b border-[#f0f0f0]">
            <div className="w-16 h-16 rounded-xl bg-[#f7f7f7] border border-[#ebebeb] relative overflow-hidden shrink-0">
              {previewImage ? (
                <Image
                  src={previewImage}
                  alt={product.productName}
                  fill
                  sizes="64px"
                  className="object-contain p-1.5"
                />
              ) : null}
            </div>
            <div className="min-w-0 flex-1">
              <p className="text-[0.92rem] font-semibold text-ink leading-snug line-clamp-2 m-0">
                {product.productName}
              </p>
              <div className="flex items-baseline gap-2 mt-1 flex-wrap">
                <span className="text-[1rem] font-bold text-brand">
                  {formatPrice(currentPrice)}
                </span>
                {variantPromo && (
                  <span className="text-xs text-neutral-400 line-through">
                    {formatPrice(originalPrice)}
                  </span>
                )}
                {selectedVariant && (
                  <span className="text-xs text-muted">
                    ·{" "}
                    {maxStock > 0
                      ? `Còn ${maxStock} sản phẩm`
                      : "Tạm hết hàng"}
                  </span>
                )}
              </div>
            </div>
          </div>

          {/* Chọn biến thể */}
          <VariantSelector
            attributes={product.variantAttributes}
            variants={product.variants}
            selectedVariant={selectedVariant}
            onVariantChange={handleVariantChange}
          />

          {/* Số lượng */}
          <div className="flex items-center justify-between gap-3 pt-1">
            <span className="text-sm font-semibold text-ink">Số lượng</span>
            <QuantityInput
              value={quantity}
              min={1}
              max={Math.max(1, maxStock)}
              disabled={!isAvailable}
              emptyDisplay="-"
              onChange={setQuantity}
              ariaLabel="Số lượng mua ngay"
            />
          </div>
        </div>

        <div className="px-5 py-4 bg-[#fafafa] border-t border-[#efefef] flex items-center gap-3">
          <button
            type="button"
            onClick={onClose}
            className="py-2.5 px-4 rounded-xl border border-[#e5e5e7] bg-white text-ink text-sm font-semibold cursor-pointer hover:bg-[#f5f5f7]"
          >
            Hủy
          </button>
          <button
            type="button"
            disabled={!isAvailable}
            onClick={() => {
              if (selectedVariant && isAvailable) {
                onConfirm(selectedVariant.variantId, quantity);
              }
            }}
            className="flex-1 inline-flex items-center justify-center gap-1.5 py-2.5 px-4 rounded-xl border-none bg-brand text-white text-sm font-semibold cursor-pointer transition-colors hover:enabled:bg-brand-hover disabled:bg-neutral-200 disabled:text-neutral-400 disabled:cursor-not-allowed"
          >
            {isAvailable ? (
              <>
                <span>Tiếp tục thanh toán</span>
                <ArrowRightIcon className="w-4 h-4 shrink-0" />
              </>
            ) : (
              "Vui lòng chọn phiên bản"
            )}
          </button>
        </div>
      </div>
    </div>
  );
}
