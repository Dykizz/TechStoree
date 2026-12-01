"use client";

import { useState } from "react";
import Image from "next/image";
import Link from "next/link";
import type { CartItem } from "@/lib/types/cart";
import { formatPrice } from "@/lib/products-client";
import { resolveCartItemImage } from "@/lib/context/CartContext";
import QuantityInput from "@/components/ui/QuantityInput";
import { cn } from "@/lib/utils";

export interface CartItemRowProps {
  item: CartItem;
  onRemove: () => void;
  onUpdateQty: (newQty: number) => void;
  busy: boolean;
  onClose?: () => void;
  selectable?: boolean;
  selected?: boolean;
  onToggleSelect?: () => void;
}

export default function CartItemRow({
  item,
  onRemove,
  onUpdateQty,
  busy,
  onClose,
  selectable = false,
  selected = true,
  onToggleSelect,
}: CartItemRowProps) {
  const [imgFailed, setImgFailed] = useState(false);
  const resolvedImg = resolveCartItemImage(item.imageUrl);

  return (
    <li
      className={cn(
        "flex items-center gap-3 py-3 border-b border-gray-100 last:border-b-0 relative transition-opacity",
        selectable && !selected && "opacity-60"
      )}
    >
      {selectable && (
        <input
          type="checkbox"
          checked={selected}
          onChange={(e) => {
            e.stopPropagation();
            onToggleSelect?.();
          }}
          aria-label={`Chọn ${item.productName}`}
          className="w-4 h-4 rounded accent-brand cursor-pointer shrink-0"
        />
      )}
      <Link
        href={`/products/${item.productId}`}
        className="shrink-0 no-underline"
        onClick={onClose}
        title={item.productName}
      >
        <div className="w-16 h-16 rounded-lg overflow-hidden bg-gray-50 border border-gray-200 flex items-center justify-center">
          {resolvedImg && !imgFailed ? (
            <Image
              width={64}
              height={64}
              unoptimized
              src={resolvedImg}
              alt={item.productName}
              className="w-full h-full object-contain"
              onError={() => setImgFailed(true)}
              loading="lazy"
            />
          ) : (
            <div className="text-gray-400 flex items-center justify-center">
              <svg
                width="22"
                height="22"
                viewBox="0 0 24 24"
                fill="none"
                stroke="currentColor"
                strokeWidth="1.5"
                strokeLinecap="round"
                strokeLinejoin="round"
              >
                <rect x="2" y="3" width="20" height="14" rx="2" ry="2" />
                <line x1="8" y1="21" x2="16" y2="21" />
                <line x1="12" y1="17" x2="12" y2="21" />
              </svg>
            </div>
          )}
        </div>
      </Link>

      <div className="flex-1 min-w-0 flex flex-col gap-1">
        <Link
          href={`/products/${item.productId}`}
          className="text-sm font-medium text-ink no-underline truncate block hover:text-brand transition-colors"
          onClick={onClose}
          title={item.productName}
        >
          {item.productName}
        </Link>

        {(item.variantName ||
          Object.values(item.attributes || {}).length > 0) && (
          <div className="text-xs text-muted truncate">
            {item.variantName || Object.values(item.attributes).join(" · ")}
          </div>
        )}

        <div className="flex items-center justify-between gap-2 mt-0.5">
          <span className="text-sm font-semibold text-brand">{formatPrice(item.price)}</span>
          <QuantityInput
            value={item.quantity}
            min={1}
            max={Math.max(1, item.stockQuantity)}
            disabled={busy}
            commitOnBlurOnly
            allowDecrementToZero
            stopPropagation
            size="sm"
            onChange={onUpdateQty}
            ariaLabel={`Số lượng ${item.productName}`}
          />
        </div>
      </div>

      <button
        type="button"
        className="bg-transparent border-none text-gray-400 cursor-pointer p-1.5 rounded-lg flex items-center justify-center transition-colors duration-150 ml-0.5 hover:text-brand hover:bg-[#fff5f5]"
        onClick={(e) => {
          e.preventDefault();
          e.stopPropagation();
          onRemove();
        }}
        aria-label={`Xóa ${item.productName}`}
        title="Xóa khỏi giỏ hàng"
      >
        <svg
          width="16"
          height="16"
          viewBox="0 0 24 24"
          fill="none"
          stroke="currentColor"
          strokeWidth="2"
          strokeLinecap="round"
          strokeLinejoin="round"
        >
          <polyline points="3 6 5 6 21 6" />
          <path d="M19 6v14a2 2 0 0 1-2 2H7a2 2 0 0 1-2-2V6m3 0V4a2 2 0 0 1 2-2h4a2 2 0 0 1 2 2v2" />
        </svg>
      </button>
    </li>
  );
}
