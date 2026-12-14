"use client";

import Link from "next/link";
import { useParams } from "next/navigation";
import { useEffect, useState } from "react";
import { useProtectedSession } from "@/lib/use-protected-session";
import {
  cancelOrderApi,
  mapOrder,
  type BackendOrder,
} from "@/lib/orders-api";
import { formatPrice } from "@/lib/products-client";
import type { Order } from "@/lib/types/order";
import CancelOrderModal from "@/components/orders/CancelOrderModal";
import { ToastContainer, useToast } from "@/components/ui/Toast";

const STATUS_LABELS: Record<string, { label: string; cls: string }> = {
  PENDING: { label: "Chờ xác nhận", cls: "bg-[#fef3c7] text-[#92400e] border-[#fde68a]" },
  CONFIRMED: { label: "Đã xác nhận", cls: "bg-[#e0f2fe] text-[#075985] border-[#bae6fd]" },
  SHIPPING: { label: "Đang giao hàng", cls: "bg-[#ede9fe] text-[#5b21b6] border-[#ddd6fe]" },
  DELIVERED: { label: "Đã giao hàng", cls: "bg-[#dcfce7] text-[#166534] border-[#bbf7d0]" },
  COMPLETED: { label: "Hoàn thành", cls: "bg-[#dcfce7] text-[#166534] border-[#bbf7d0]" },
  CANCELLED: { label: "Đã hủy", cls: "bg-[#fee2e2] text-[#991b1b] border-[#fecaca]" },
  RETURNED: { label: "Đã hoàn hàng", cls: "bg-[#f3f4f6] text-[#374151] border-[#e5e7eb]" },
};

function formatDateTime(value?: string | null) {
  if (!value) return "—";
  const d = new Date(value);
  if (Number.isNaN(d.getTime())) return "—";
  return d.toLocaleString("vi-VN", {
    day: "2-digit",
    month: "2-digit",
    year: "numeric",
    hour: "2-digit",
    minute: "2-digit",
  });
}

export default function OrderDetailPage() {
  const params = useParams<{ id: string }>();
  const id = params?.id ?? "";
  const session = useProtectedSession();

  const [order, setOrder] = useState<Order | null>(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState("");
  const [cancelling, setCancelling] = useState(false);
  const [cancelModalOpen, setCancelModalOpen] = useState(false);
  const [copied, setCopied] = useState(false);
  const { toasts, showToast, dismissToast } = useToast();

  const loadOrder = async () => {
    if (!id) return;
    setLoading(true);
    setError("");
    try {
      const res = await fetch(`/api/orders/${id}`, { cache: "no-store" });
      const body = await res.json().catch(() => ({}));
      if (!res.ok || !body?.success || !body?.data) {
        throw new Error(body?.message || "Không tìm thấy thông tin đơn hàng.");
      }
      setOrder(mapOrder(body.data as BackendOrder));
    } catch (e) {
      setError(e instanceof Error ? e.message : "Không thể tải chi tiết đơn hàng.");
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    if (session.status === "ready") {
      loadOrder();
    }
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [session.status, id]);

  const handleCancel = () => {
    if (!order || cancelling) return;
    setCancelModalOpen(true);
  };

  const handleConfirmCancel = async (reason: string) => {
    if (!order || cancelling) return;
    setCancelling(true);
    try {
      await cancelOrderApi(order.orderId, reason);
      setCancelModalOpen(false);
      await loadOrder();
      showToast({
        type: "success",
        message: `Đã hủy đơn hàng ${order.orderCode} thành công.`,
      });
    } catch (e) {
      setCancelModalOpen(false);
      showToast({
        type: "error",
        message: e instanceof Error ? e.message : "Không thể hủy đơn hàng.",
        duration: 5000,
      });
    } finally {
      setCancelling(false);
    }
  };

  if (session.status !== "ready" || loading) {
    return (
      <main className="min-h-[calc(100vh-68px)] bg-[#fbfbfb] px-4 py-8 pb-20 sm:px-6">
        <div className="max-w-[1020px] mx-auto rounded-2xl border border-[#e5e7eb] bg-white p-8 text-center text-[#666666]">
          Đang tải chi tiết đơn hàng...
        </div>
      </main>
    );
  }

  if (error || !order) {
    return (
      <main className="min-h-[calc(100vh-68px)] bg-[#fbfbfb] px-4 py-8 pb-20 sm:px-6">
        <div className="max-w-[1020px] mx-auto rounded-2xl border border-[#fecaca] bg-white p-8 text-center">
          <p className="text-[#b91c1c] font-semibold mb-4">
            {error || "Không tìm thấy đơn hàng."}
          </p>
          <Link
            href="/orders"
            className="inline-flex items-center px-4 py-2 rounded-lg bg-[#111111] text-white text-sm font-medium no-underline"
          >
            ← Quay lại danh sách đơn hàng
          </Link>
        </div>
      </main>
    );
  }

  const st = STATUS_LABELS[order.status] ?? {
    label: order.status,
    cls: "bg-[#f3f4f6] text-[#374151] border-[#e5e7eb]",
  };
  const canPayBanking =
    order.paymentMethod === "BANKING" &&
    order.paymentStatus === "UNPAID" &&
    order.status !== "CANCELLED";
  const canCancel = order.status === "PENDING";

  const handleCopyCode = () => {
    if (typeof navigator !== "undefined" && navigator.clipboard) {
      void navigator.clipboard.writeText(order.orderCode);
    }
    setCopied(true);
    showToast({
      type: "info",
      message: `Đã sao chép mã đơn ${order.orderCode}`,
      duration: 2500,
    });
    setTimeout(() => setCopied(false), 1800);
  };

  return (
    <main className="min-h-[calc(100vh-68px)] bg-[#fbfbfb] px-4 py-8 pb-20 sm:px-6">
      <div className="max-w-[1020px] mx-auto flex flex-col gap-6">
        <div className="flex flex-wrap items-center justify-between gap-3 px-1">
          <Link
            href="/orders"
            className="text-sm font-semibold text-[#55555b] hover:text-[#111827] no-underline transition-colors"
          >
            ← Quay lại danh sách đơn hàng
          </Link>
          <span className="text-xs sm:text-sm text-[#6b7280]">
            Đặt lúc: {formatDateTime(order.createdAt)}
          </span>
        </div>

        <article className="bg-white border border-[#e5e7eb] rounded-2xl p-6 sm:p-8 flex flex-col gap-7 shadow-[0_2px_12px_rgba(0,0,0,0.03)]">
          {/* Header */}
          <div className="flex flex-wrap items-start justify-between gap-4 pb-5 border-b border-[#eeeeee]">
            <div>
              <div className="text-xs text-[#6b7280] mb-1">Chi tiết đơn hàng</div>
              <button
                type="button"
                onClick={handleCopyCode}
                title="Sao chép mã đơn hàng"
                className="inline-flex items-center gap-2.5 text-xl sm:text-2xl font-bold text-[#111827] hover:text-brand transition-colors bg-transparent border-0 p-0 cursor-pointer"
              >
                <span>{order.orderCode}</span>
                <span className="text-xs font-medium text-[#6b7280] bg-[#f3f4f6] px-2.5 py-1 rounded-lg">
                  {copied ? "Đã chép" : "Sao chép"}
                </span>
              </button>
            </div>

            <div className="flex flex-wrap items-center gap-2.5">
              <span className={`px-3.5 py-1.5 rounded-lg text-xs font-semibold border ${st.cls}`}>
                {st.label}
              </span>
              <span
                className={`px-3.5 py-1.5 rounded-lg text-xs font-semibold border ${
                  order.paymentStatus === "PAID"
                    ? "bg-[#ecfdf5] text-[#047857] border-[#6ee7b7]"
                    : "bg-[#fffbeb] text-[#b45309] border-[#fcd34d]"
                }`}
              >
                {order.paymentStatus === "PAID" ? "Đã thanh toán" : "Chưa thanh toán"}
              </span>
            </div>
          </div>

          {/* Info grid */}
          <div className="grid grid-cols-1 sm:grid-cols-2 gap-5 text-sm bg-[#f9fafb] p-5 sm:p-6 rounded-xl border border-[#eeeeee]">
            <div className="flex flex-col gap-1.5">
              <div className="text-xs font-medium text-[#6b7280]">Thanh toán</div>
              <div className="font-semibold text-[#111827] leading-relaxed">
                {order.paymentMethod === "BANKING"
                  ? "Chuyển khoản ngân hàng"
                  : "Thanh toán khi nhận hàng (COD)"}{" "}
                • {order.paymentStatus === "PAID" ? "Đã thanh toán" : "Chưa thanh toán"}
              </div>
              {order.paidAt && (
                <div className="text-xs text-[#6b7280]">
                  Thanh toán lúc: {formatDateTime(order.paidAt)}
                </div>
              )}
            </div>
            <div className="flex flex-col gap-1.5">
              <div className="text-xs font-medium text-[#6b7280]">Người nhận</div>
              <div className="font-semibold text-[#111827] leading-relaxed">
                {order.recipientName} · {order.recipientPhone}
              </div>
            </div>
            <div className="sm:col-span-2 pt-4 border-t border-[#e5e7eb]/70 flex flex-col gap-1.5">
              <div className="text-xs font-medium text-[#6b7280]">Địa chỉ giao hàng</div>
              <div className="text-[#111827] leading-relaxed">{order.shippingAddress}</div>
              {order.note && (
                <div className="text-xs text-[#6b7280] pt-1">Ghi chú: {order.note}</div>
              )}
            </div>
          </div>

          {order.cancellationReason && (
            <div className="p-4 rounded-xl bg-[#fff1f2] border border-[#fecdd3] text-sm text-[#9f1239]">
              <span className="font-semibold">Lý do hủy đơn:</span> {order.cancellationReason}
            </div>
          )}

          {/* Items */}
          <div className="flex flex-col gap-3">
            <div className="text-xs font-semibold text-[#6b7280] uppercase tracking-wider">
              Sản phẩm ({order.items.length})
            </div>
            <div className="divide-y divide-[#f3f4f6]">
              {order.items.map((item) => (
                <div key={item.orderItemId} className="py-4 flex items-center gap-4">
                  <Link
                    href={item.productId > 0 ? `/products/${item.productId}` : "/products"}
                    className="w-16 h-16 rounded-xl border border-[#eeeeee] bg-[#f9fafb] overflow-hidden shrink-0 flex items-center justify-center"
                  >
                    {item.imageUrl ? (
                      // eslint-disable-next-line @next/next/no-img-element
                      <img
                        src={item.imageUrl}
                        alt={item.productName}
                        className="w-full h-full object-contain"
                      />
                    ) : (
                      <span className="text-[11px] text-[#9ca3af]">No img</span>
                    )}
                  </Link>
                  <div className="flex-1 min-w-0">
                    <Link
                      href={item.productId > 0 ? `/products/${item.productId}` : "/products"}
                      className="text-[0.95rem] font-semibold text-[#111827] hover:text-brand no-underline truncate block"
                    >
                      {item.productName}
                    </Link>
                    <div className="flex flex-wrap items-center gap-2.5 mt-1.5">
                      {item.variantName && (
                        <span className="text-xs text-[#6b7280] bg-[#f3f4f6] px-2.5 py-0.5 rounded-md">
                          {item.variantName}
                        </span>
                      )}
                      <span className="text-xs text-[#6b7280]">
                        {formatPrice(item.unitPrice)} × {item.quantity}
                      </span>
                    </div>
                  </div>
                  <div className="text-base font-bold text-[#111827] tabular-nums shrink-0">
                    {formatPrice(item.unitPrice * item.quantity)}
                  </div>
                </div>
              ))}
            </div>
          </div>

          {/* Payment & discount breakdown */}
          <div className="bg-[#f9fafb] p-5 sm:p-6 rounded-xl border border-[#eeeeee] flex flex-col gap-3.5 text-sm">
            <div className="text-xs font-semibold text-[#6b7280] uppercase tracking-wider pb-2.5 border-b border-[#e5e7eb]">
              Chi tiết thanh toán & giảm giá
            </div>
            <div className="flex justify-between items-center">
              <span className="text-[#6b7280]">Tạm tính tiền hàng</span>
              <span className="font-medium text-[#111827] tabular-nums">
                {formatPrice(order.subtotalAmount)}
              </span>
            </div>
            {(order.orderPromotionDiscountAmount ?? 0) > 0 && (
              <div className="flex justify-between items-center gap-4 text-[#16a34a] font-medium">
                <span>
                  Khuyến mãi đơn hàng
                  {order.orderPromotionName ? ` (${order.orderPromotionName})` : ""}
                </span>
                <span className="tabular-nums shrink-0">
                  - {formatPrice(order.orderPromotionDiscountAmount ?? 0)}
                </span>
              </div>
            )}
            {order.discountAmount > 0 && (
              <div className="flex justify-between items-center gap-4 text-[#16a34a] font-medium">
                <span>Voucher{order.voucherCode ? ` (${order.voucherCode})` : ""}</span>
                <span className="tabular-nums shrink-0">- {formatPrice(order.discountAmount)}</span>
              </div>
            )}
            <div className="flex justify-between items-center">
              <span className="text-[#6b7280]">Phí vận chuyển</span>
              <span className="font-medium text-[#111827]">Miễn phí</span>
            </div>
            <div className="flex justify-between items-center pt-3.5 border-t border-[#e5e7eb]">
              <span className="text-base font-semibold text-[#111827]">Tổng thanh toán</span>
              <span className="text-xl font-bold text-brand tabular-nums">
                {formatPrice(order.totalAmount)}
              </span>
            </div>
          </div>

          {(canCancel || canPayBanking) && (
            <div className="pt-2 flex flex-wrap justify-end gap-3">
              {canPayBanking && (
                <Link
                  href={`/checkout?orderId=${order.orderId}`}
                  className="inline-flex items-center px-5 py-2.5 rounded-xl bg-[#bd202d] text-white text-sm font-semibold no-underline"
                >
                  Thanh toán chuyển khoản
                </Link>
              )}
              {canCancel && (
                <button
                  type="button"
                  disabled={cancelling}
                  onClick={handleCancel}
                  className="px-5 py-2.5 rounded-xl border border-[#fecdd3] bg-white text-[#e11d48] text-sm font-semibold hover:bg-[#fff1f2] cursor-pointer"
                >
                  {cancelling ? "Đang hủy..." : "Hủy đơn hàng"}
                </button>
              )}
            </div>
          )}
        </article>
      </div>

      <CancelOrderModal
        open={cancelModalOpen}
        orderCode={order.orderCode}
        isSubmitting={cancelling}
        onClose={() => setCancelModalOpen(false)}
        onConfirm={(reason) => void handleConfirmCancel(reason)}
      />

      <ToastContainer toasts={toasts} onDismiss={dismissToast} />
    </main>
  );
}
