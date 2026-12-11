"use client";

import Image from "next/image";
import Link from "next/link";
import { useState } from "react";
import { formatPrice } from "@/lib/products-client";
import type { Order, OrderItem } from "@/lib/types/order";
import OrderReviewActions from "@/components/reviews/OrderReviewActions";
import { ArrowUpRightIcon, CalendarIcon, CheckIcon, ClockIcon } from "@/components/ui/icons";
import { ORDER_TABS } from "./OrderFilterBar";
import { cn } from "@/lib/utils";

export function formatOrderDateTime(dateStr?: string | null): string {
  if (!dateStr) return "";
  const d = new Date(dateStr);
  if (isNaN(d.getTime())) return "";
  const hours = String(d.getHours()).padStart(2, "0");
  const minutes = String(d.getMinutes()).padStart(2, "0");
  const day = String(d.getDate()).padStart(2, "0");
  const month = String(d.getMonth() + 1).padStart(2, "0");
  const year = d.getFullYear();
  return `${hours}:${minutes} · ${day}/${month}/${year}`;
}

const getStatusBadgeClass = (status: Order["status"]) => {
  switch (status) {
    case "PENDING":
      return "bg-[#fffbeb] text-[#b45309] border-[#fcd34d]";
    case "CONFIRMED":
      return "bg-[#eff6ff] text-[#1d4ed8] border-[#93c5fd]";
    case "SHIPPING":
      return "bg-[#eff6ff] text-[#1d4ed8] border-[#93c5fd]";
    case "DELIVERED":
    case "COMPLETED":
      return "bg-[#ecfdf5] text-[#047857] border-[#6ee7b7]";
    case "CANCELLED":
      return "bg-[#fff1f2] text-[#be123c] border-[#fda4af]";
    default:
      return "bg-neutral-100 text-neutral-700 border-neutral-300";
  }
};

interface OrderCardProps {
  order: Order;
  busy: boolean;
  actionId: string;
  onReorder: (item: OrderItem) => void;
  onCancel: (order: Order) => void;
  onCopyCode?: (code: string) => void;
}

export default function OrderCard({
  order,
  busy,
  actionId,
  onReorder,
  onCancel,
  onCopyCode,
}: OrderCardProps) {
  const [expanded, setExpanded] = useState(false);
  const [copied, setCopied] = useState(false);

  const visibleItems = expanded ? order.items : order.items.slice(0, 2);
  const hiddenCount = Math.max(0, order.items.length - 2);

  const isAwaitingPayment =
    order.paymentMethod !== "COD" &&
    order.paymentStatus !== "PAID" &&
    order.status !== "CANCELLED";

  const handleCopy = () => {
    if (typeof navigator !== "undefined" && navigator.clipboard) {
      void navigator.clipboard.writeText(order.orderCode);
    }
    setCopied(true);
    onCopyCode?.(order.orderCode);
    setTimeout(() => setCopied(false), 1800);
  };

  return (
    <article className="bg-white border border-[#e5e7eb] rounded-2xl overflow-hidden shadow-[0_2px_10px_rgba(0,0,0,0.02)] hover:border-[#cbd5e1] hover:shadow-[0_6px_20px_rgba(0,0,0,0.04)] transition-all duration-200">
      {/* Header */}
      <div className="bg-[#fafafa] px-4 sm:px-6 py-3.5 border-b border-[#eeeeee] flex flex-wrap items-center justify-between gap-3">
        <div className="flex flex-wrap items-center gap-x-3 gap-y-1">
          <button
            type="button"
            onClick={handleCopy}
            title="Sao chép mã đơn hàng"
            className="inline-flex items-center gap-1.5 text-[1rem] font-bold text-[#111827] tracking-[0.03em] hover:text-brand transition-colors cursor-pointer bg-transparent border-0 p-0"
          >
            <span>{order.orderCode}</span>
            {copied ? (
              <CheckIcon className="w-3.5 h-3.5 text-[#16a34a] shrink-0" />
            ) : (
              <svg
                className="w-3.5 h-3.5 text-[#9ca3af] shrink-0"
                fill="none"
                viewBox="0 0 24 24"
                stroke="currentColor"
                strokeWidth="2"
                aria-hidden="true"
              >
                <rect x="9" y="9" width="13" height="13" rx="2" />
                <path d="M5 15H4a2 2 0 0 1-2-2V4a2 2 0 0 1 2-2h9a2 2 0 0 1 2 2v1" />
              </svg>
            )}
          </button>

          <span className="text-[0.8rem] text-[#6b7280] inline-flex items-center gap-1">
            <CalendarIcon className="w-3.5 h-3.5 shrink-0" />
            <span>{formatOrderDateTime(order.createdAt)}</span>
          </span>
        </div>

        <div className="flex flex-wrap items-center gap-2.5">
          <span
            className={cn(
              "text-[0.78rem] font-medium inline-flex items-center gap-1",
              order.paymentStatus === "PAID" ? "text-[#16a34a]" : "text-[#d97706]"
            )}
          >
            {order.paymentStatus === "PAID" ? (
              <CheckIcon className="w-3.5 h-3.5 shrink-0" />
            ) : (
              <ClockIcon className="w-3.5 h-3.5 shrink-0" />
            )}
            <span>
              {order.paymentStatus === "PAID" ? "Đã thanh toán" : "Chưa thanh toán"} (
              {order.paymentMethod === "COD" ? "COD" : "VietQR"})
            </span>
          </span>

          <span
            className={cn(
              "text-[0.76rem] font-semibold px-2.5 py-1 rounded-lg tracking-[0.02em] inline-flex items-center border",
              getStatusBadgeClass(order.status)
            )}
          >
            {ORDER_TABS.find((t) => t.key === order.status)?.label || order.status}
          </span>
        </div>
      </div>

      {/* Cancel Banner */}
      {order.status === "CANCELLED" && (
        <div className="mt-3.5 mx-4 sm:mx-6 p-3 sm:px-4 bg-[#fff1f2] border border-[#fecdd3] rounded-xl flex flex-col gap-1">
          <div className="flex items-center gap-2 text-[0.84rem] font-semibold text-[#be123c]">
            <span>Đơn hàng đã bị hủy</span>
            <span className="text-[0.78rem] font-normal text-[#881337] opacity-80">
              · Lúc {formatOrderDateTime(order.cancelledAt || order.updatedAt)}
            </span>
          </div>
          <p className="m-0 text-[0.82rem] text-[#9f1239] leading-[1.45]">
            <strong>Lý do hủy:</strong>{" "}
            {order.cancellationReason || "Không có lý do cụ thể."}
          </p>
        </div>
      )}

      {/* Items */}
      <div className="px-4 sm:px-6 divide-y divide-[#f3f4f6]">
        {visibleItems.map((item) => {
          const itemHref = isAwaitingPayment
            ? `/checkout?orderId=${order.orderId}`
            : item.productId && item.productId > 0
              ? `/products/${item.productId}`
              : `/products?search=${encodeURIComponent(item.productName)}`;
          const itemTitle = isAwaitingPayment
            ? "Đơn hàng đang chờ thanh toán - Bấm để vào lại trang thanh toán quét mã QR"
            : item.productName;

          return (
            <div className="py-4" key={item.orderItemId}>
              <div className="flex items-center gap-3.5">
                <Link
                  href={itemHref}
                  className="w-14 h-14 sm:w-16 sm:h-16 rounded-xl bg-[#f7f7f7] border border-[#eeeeee] overflow-hidden relative shrink-0 flex items-center justify-center"
                  title={itemTitle}
                >
                  {item.imageUrl && (
                    <Image
                      src={item.imageUrl}
                      alt={item.productName}
                      fill
                      sizes="64px"
                      className="w-full h-full object-contain"
                    />
                  )}
                </Link>
                <div className="flex-1 min-w-0">
                  <Link
                    href={itemHref}
                    title={itemTitle}
                    className="text-[0.92rem] font-semibold text-[#111827] no-underline leading-[1.35] line-clamp-2 hover:text-brand transition-colors"
                  >
                    {item.productName}
                  </Link>
                  <div className="flex flex-wrap items-center gap-2 mt-1">
                    {item.variantName && (
                      <span className="text-[0.75rem] text-[#6b7280] bg-[#f3f4f6] px-2 py-0.5 rounded-md">
                        {item.variantName}
                      </span>
                    )}
                    <span className="text-[0.78rem] text-[#6b7280]">
                      Số lượng: <strong className="text-[#111827]">×{item.quantity}</strong>
                    </span>
                  </div>
                </div>

                <div className="flex flex-col sm:flex-row sm:items-center gap-2 sm:gap-3 shrink-0 text-right">
                  <span className="text-[0.92rem] font-bold text-[#111827] tabular-nums">
                    {formatPrice(item.unitPrice)}
                  </span>
                  <button
                    type="button"
                    className="inline-flex items-center justify-center px-3.5 py-1.5 rounded-xl bg-[#111827] text-white text-[0.78rem] font-semibold cursor-pointer hover:bg-brand transition-colors duration-150"
                    disabled={!!actionId || busy}
                    onClick={() => void onReorder(item)}
                  >
                    Mua lại
                  </button>
                </div>
              </div>

              {order.status === "DELIVERED" && (
                <div className="mt-2 text-right">
                  <OrderReviewActions orderItemId={String(item.orderItemId)} />
                </div>
              )}
            </div>
          );
        })}
      </div>

      {hiddenCount > 0 && (
        <div className="px-4 sm:px-6 pb-3">
          <button
            type="button"
            onClick={() => setExpanded((prev) => !prev)}
            className="text-[0.8rem] font-semibold text-brand hover:underline bg-transparent border-0 p-0 cursor-pointer"
          >
            {expanded ? "Thu gọn danh sách" : `Xem thêm ${hiddenCount} sản phẩm khác`}
          </button>
        </div>
      )}

      {/* Clean Footer: only final total on left + action buttons on right */}
      <div className="px-4 sm:px-6 py-3.5 bg-[#fafafa] border-t border-[#eeeeee] flex flex-col sm:flex-row sm:items-center justify-between gap-3">
        <div className="flex items-baseline gap-2">
          <span className="text-[0.84rem] text-[#6b7280]">Thành tiền:</span>
          <span className="text-[1.12rem] font-bold text-[#111827] tabular-nums">
            {formatPrice(order.totalAmount)}
          </span>
        </div>

        <div className="flex flex-wrap items-center gap-2">
          {isAwaitingPayment && (
            <Link
              href={`/checkout?orderId=${order.orderId}`}
              className="inline-flex items-center gap-1 px-3.5 py-2 rounded-xl bg-[#bd202d] text-white text-[0.8rem] font-semibold hover:bg-brand-hover no-underline transition-colors"
            >
              <span>Thanh toán chuyển khoản</span>
              <ArrowUpRightIcon className="w-3.5 h-3.5 shrink-0" />
            </Link>
          )}
          <Link
            href={`/orders/${order.orderId}`}
            className="px-3.5 py-2 rounded-xl border border-[#d1d5db] bg-white text-[#111827] text-[0.8rem] font-semibold hover:bg-[#f3f4f6] no-underline transition-colors"
          >
            Xem chi tiết
          </Link>
          {order.status === "PENDING" && (
            <button
              type="button"
              className="px-3.5 py-2 rounded-xl border border-[#fecdd3] bg-white text-[#e11d48] text-[0.8rem] font-semibold hover:bg-[#fff1f2] cursor-pointer transition-colors"
              disabled={busy}
              onClick={() => onCancel(order)}
            >
              Hủy đơn
            </button>
          )}
        </div>
      </div>
    </article>
  );
}
