"use client";

import Image from "next/image";
import Link from "next/link";
import {
  useCallback,
  useEffect,
  useMemo,
  useRef,
  useState,
  useSyncExternalStore,
} from "react";
import { ArrowRightIcon, CheckIcon } from "@/components/ui/icons";
import { publishNotification } from "@/lib/customer-notifications";
import { formatPrice } from "@/lib/products-client";
import type { Order } from "@/lib/types/order";
import { cn } from "@/lib/utils";
import CheckoutSteps from "./CheckoutSteps";

const orderStatuses: Record<Order["status"], string> = {
  PENDING: "Chờ xác nhận",
  CONFIRMED: "Đã xác nhận",
  SHIPPING: "Đang giao hàng",
  DELIVERED: "Đã giao hàng",
  COMPLETED: "Đã hoàn thành",
  CANCELLED: "Đã hủy",
};

const showDemoPayButton =
  process.env.NODE_ENV !== "production" ||
  process.env.NEXT_PUBLIC_ENABLE_DEMO_PAY === "true";

function formatOrderDate(value?: string) {
  if (!value) return null;
  const date = new Date(value);
  if (Number.isNaN(date.getTime())) return null;
  return new Intl.DateTimeFormat("vi-VN", {
    hour: "2-digit",
    minute: "2-digit",
    day: "2-digit",
    month: "2-digit",
    year: "numeric",
  }).format(date);
}

const emptySubscribe = () => () => {};
const getServerOrigin = () => process.env.NEXT_PUBLIC_SITE_URL ?? "";
const getClientOrigin = () =>
  process.env.NEXT_PUBLIC_SITE_URL || window.location.origin;

export default function OrderConfirmation({ order }: { order: Order }) {
  const heading = useRef<HTMLHeadingElement>(null);
  const receipt = useRef<HTMLElement>(null);
  const copyTimerRef = useRef<ReturnType<typeof setTimeout> | null>(null);

  const [copiedKey, setCopiedKey] = useState<string | null>(null);
  const siteOrigin = useSyncExternalStore(
    emptySubscribe,
    getClientOrigin,
    getServerOrigin,
  );
  const [failedQrUrl, setFailedQrUrl] = useState<string | null>(null);
  const [paymentConfirmed, setPaymentConfirmed] = useState(
    order.paymentStatus === "PAID",
  );
  const [isSimulating, setIsSimulating] = useState(false);
  const [simError, setSimError] = useState("");

  const isBanking = order.paymentMethod === "BANKING";
  const effectivePaid = order.paymentStatus === "PAID" || paymentConfirmed;
  const formattedCreatedAt = formatOrderDate(order.createdAt);
  const totalUnitCount = (order.items || []).reduce(
    (sum, it) => sum + it.quantity,
    0,
  );

  const scanPayUrl = useMemo(() => {
    if (!siteOrigin) return "";
    return `${siteOrigin}/api/orders/${order.orderId}/scan-pay`;
  }, [siteOrigin, order.orderId]);

  const qrUrl = scanPayUrl
    ? `https://api.qrserver.com/v1/create-qr-code/?size=260x260&margin=8&data=${encodeURIComponent(scanPayUrl)}`
    : null;
  const qrImageError = Boolean(qrUrl && failedQrUrl === qrUrl);

  const notifyPaymentSuccess = useCallback(
    (message: string) => {
      if (!order.userId) return;
      publishNotification(order.userId, {
        id: `payment:${order.orderId}`,
        kind: "order",
        title: "Thanh toán thành công",
        message,
        href: `/orders?code=${encodeURIComponent(order.orderCode)}`,
      });
    },
    [order.userId, order.orderId, order.orderCode],
  );

  // Lắng nghe trạng thái thanh toán tuần tự (không chồng request, tự hủy khi unmount)
  useEffect(() => {
    if (!isBanking || effectivePaid) return;

    let cancelled = false;
    let timerId: ReturnType<typeof setTimeout> | null = null;
    let controller: AbortController | null = null;

    const pollPaymentStatus = async () => {
      controller = new AbortController();
      try {
        const res = await fetch(`/api/orders/${order.orderId}/check-payment`, {
          cache: "no-store",
          signal: controller.signal,
        });
        if (res.ok) {
          const data = await res.json();
          if (!cancelled && data?.isPaid) {
            setPaymentConfirmed(true);
            notifyPaymentSuccess(
              `Đơn hàng ${order.orderCode} đã quét mã và hoàn tất thanh toán thành công!`,
            );
            return;
          }
        }
      } catch (err) {
        if (err instanceof DOMException && err.name === "AbortError") {
          return;
        }
        // Bỏ qua lỗi mạng tạm thời trong vòng polling nền
      }

      if (!cancelled) {
        timerId = setTimeout(pollPaymentStatus, 2000);
      }
    };

    timerId = setTimeout(pollPaymentStatus, 2000);

    return () => {
      cancelled = true;
      controller?.abort();
      if (timerId !== null) clearTimeout(timerId);
    };
  }, [isBanking, effectivePaid, order.orderId, order.orderCode, notifyPaymentSuccess]);

  useEffect(() => {
    return () => {
      if (copyTimerRef.current !== null) {
        clearTimeout(copyTimerRef.current);
      }
    };
  }, []);

  const copyToClipboard = async (text: string, key: string) => {
    if (typeof navigator === "undefined" || !navigator.clipboard) return;
    try {
      await navigator.clipboard.writeText(text);
      setCopiedKey(key);
      if (copyTimerRef.current !== null) {
        clearTimeout(copyTimerRef.current);
      }
      copyTimerRef.current = setTimeout(() => {
        setCopiedKey((prev) => (prev === key ? null : prev));
      }, 2000);
    } catch {
      // Clipboard API có thể bị chặn bởi trình duyệt
    }
  };

  const handleSimulateScan = async () => {
    if (effectivePaid || isSimulating) return;
    setIsSimulating(true);
    setSimError("");
    try {
      const res = await fetch(`/api/orders/${order.orderId}/scan-pay`, {
        method: "POST",
      });
      const data = await res.json();
      if (!res.ok || !data.success) {
        throw new Error(data.message || "Không thể mô phỏng quét mã.");
      }
      setPaymentConfirmed(true);
      notifyPaymentSuccess(
        `Đơn hàng ${order.orderCode} đã được quét mã và ghi nhận thanh toán thành công!`,
      );
    } catch (err: unknown) {
      setSimError(
        err instanceof Error ? err.message : "Lỗi khi mô phỏng quét mã.",
      );
    } finally {
      setIsSimulating(false);
    }
  };

  useEffect(() => {
    const reducedMotion = window.matchMedia(
      "(prefers-reduced-motion: reduce)",
    ).matches;
    receipt.current?.scrollIntoView({
      behavior: reducedMotion ? "auto" : "smooth",
      block: "start",
    });
    heading.current?.focus({ preventScroll: true });
  }, []);

  return (
    <main className="min-h-[calc(100vh-68px)] px-4 py-5 pb-16 sm:px-6 sm:py-6 sm:pb-20 bg-[#f5f5f7] text-ink leading-[1.5]">
      <section
        ref={receipt}
        className="max-w-[1200px] mx-auto min-w-0 [scroll-margin-top:84px] animate-receiptIn motion-reduce:animate-none"
        aria-labelledby="order-confirmation-title"
      >
        {/* Header + Steps Bar */}
        <header className="mb-5">
          <div className="flex items-center gap-3.5 mb-3.5 min-w-0">
            <span
              className="flex flex-none items-center justify-center w-9 h-9 rounded-full bg-ink text-white animate-iconIn motion-reduce:animate-none"
              aria-hidden="true"
            >
              <svg
                className="w-4 h-4"
                viewBox="0 0 24 24"
                fill="none"
                stroke="currentColor"
                strokeWidth="2.5"
                strokeLinecap="round"
                strokeLinejoin="round"
              >
                <path
                  className="[stroke-dasharray:30] [stroke-dashoffset:0] animate-drawCheck motion-reduce:animate-none"
                  d="M20 6 9 17l-5-5"
                />
              </svg>
            </span>

            <div className="min-w-0">
              <h1
                ref={heading}
                id="order-confirmation-title"
                tabIndex={-1}
                className="m-0 text-[1.25rem] sm:text-[1.4rem] font-semibold tracking-[-0.02em] text-ink outline-none"
              >
                Đặt hàng thành công
              </h1>
              <p className="m-0 mt-0.5 text-xs sm:text-[13px] text-muted">
                Cảm ơn bạn đã chọn TechStoree. Đơn hàng{" "}
                <strong className="text-ink font-semibold tabular-nums">
                  {order.orderCode}
                </strong>{" "}
                đã được ghi nhận.
              </p>
            </div>
          </div>

          <CheckoutSteps currentStep={3} />
        </header>

        <div className="grid grid-cols-1 lg:grid-cols-[minmax(0,1fr)_380px] gap-6 items-start">
          {/* Left Column: QR Payment (when unpaid banking) + Shipping & Order Details */}
          <div className="grid gap-5 min-w-0">
            {isBanking && effectivePaid && (
              <section
                className="p-4 sm:p-5 border border-[#e5e5e7] rounded-xl bg-white shadow-[0_1px_2px_rgba(0,0,0,0.03)]"
                aria-labelledby="transfer-title"
              >
                <div className="flex items-center gap-3.5">
                  <div
                    className="flex items-center justify-center shrink-0 w-9 h-9 rounded-full bg-ink text-white"
                    aria-hidden="true"
                  >
                    <CheckIcon width={18} height={18} strokeWidth={2.5} />
                  </div>
                  <div className="min-w-0">
                    <h2 id="transfer-title" className="text-sm font-semibold text-ink m-0">
                      Đã ghi nhận thanh toán thành công
                    </h2>
                    <p className="text-xs text-muted leading-relaxed m-0 mt-0.5">
                      Đơn hàng <strong className="text-ink">{order.orderCode}</strong> đã chuyển sang trạng thái{" "}
                      <strong className="text-ink">ĐÃ THANH TOÁN</strong> và được đồng bộ tới hệ thống xử lý đơn hàng.
                    </p>
                  </div>
                </div>
              </section>
            )}

            {isBanking && !effectivePaid && (
              <section
                className="p-5 sm:p-6 border border-[#e5e5e7] rounded-xl bg-white shadow-[0_1px_2px_rgba(0,0,0,0.03)]"
                aria-labelledby="transfer-title"
              >
                <div className="flex flex-wrap items-center justify-between gap-2 pb-4 mb-4 border-b border-[#eeeeef]">
                  <div>
                    <span className="text-brand text-[10px] font-bold tracking-[.12em] uppercase block">
                      HOÀN TẤT THANH TOÁN TỰ ĐỘNG
                    </span>
                    <h2 id="transfer-title" className="m-0 mt-1 text-base font-semibold text-ink">
                      Quét mã QR để nhận diện thanh toán
                    </h2>
                  </div>
                  <div className="inline-flex items-center gap-2 px-2.5 py-1 bg-[#fff5f5] border border-[#f5c2c7] rounded-full text-[11px] font-semibold text-brand">
                    <span
                      className="relative w-2 h-2 bg-brand rounded-full shrink-0 after:content-[''] after:absolute after:-inset-1 after:rounded-full after:border after:border-brand after:animate-radarRipple"
                      aria-hidden="true"
                    />
                    <span>Đang chờ quét mã QR…</span>
                  </div>
                </div>

                {qrUrl ? (
                  <div className="grid grid-cols-1 sm:grid-cols-[200px_minmax(0,1fr)] gap-5 items-center">
                    <div className="grid justify-items-center gap-2 p-3 border border-[#e5e5e7] rounded-xl bg-[#fafafa] w-full max-w-[220px] sm:max-w-none justify-self-center sm:justify-self-auto">
                      {qrImageError ? (
                        <div className="flex flex-col items-center justify-center w-full max-w-[176px] aspect-square rounded-md bg-white p-3 border border-[#eeeeef] text-center gap-2">
                          <span className="text-[11px] text-muted leading-snug">
                            Không thể tải ảnh mã QR. Vui lòng thử tải lại.
                          </span>
                          <button
                            type="button"
                            onClick={() => setFailedQrUrl(null)}
                            className="px-2.5 py-1 text-[11px] font-medium rounded border border-[#dedee2] bg-[#fafafa] text-ink cursor-pointer hover:bg-[#f0f0f3]"
                          >
                            Tải lại QR
                          </button>
                        </div>
                      ) : (
                        <Image
                          src={qrUrl}
                          alt={`Mã QR nhận diện cho đơn ${order.orderCode}`}
                          width={200}
                          height={200}
                          unoptimized
                          onError={() => setFailedQrUrl(qrUrl)}
                          className="block w-full max-w-[176px] h-auto rounded-md bg-white p-1 border border-[#eeeeef]"
                        />
                      )}
                      <span className="text-muted text-[11px] text-center leading-snug">
                        Mở Camera điện thoại hoặc Zalo để quét
                      </span>
                    </div>

                    <div className="grid gap-3 min-w-0">
                      <dl className="grid gap-2.5 m-0 text-xs">
                        <div className="flex flex-wrap items-center justify-between gap-2 pb-2 border-b border-[#f1f1f4]">
                          <dt className="text-muted">Mã đơn hàng</dt>
                          <dd className="m-0 flex items-center gap-2 font-semibold text-ink tabular-nums">
                            <span>{order.orderCode}</span>
                            <button
                              type="button"
                              className="inline-flex items-center gap-1 px-2 py-0.5 text-[11px] font-medium rounded border border-[#dedee2] bg-[#fafafa] text-ink cursor-pointer hover:bg-[#f0f0f3] transition-colors"
                              onClick={() => void copyToClipboard(order.orderCode, "code")}
                            >
                              {copiedKey === "code" ? (
                                <>
                                  <CheckIcon width={11} height={11} strokeWidth={2.5} />
                                  Đã chép
                                </>
                              ) : (
                                "Sao chép"
                              )}
                            </button>
                          </dd>
                        </div>

                        <div className="flex flex-wrap items-center justify-between gap-2 pb-2 border-b border-[#f1f1f4]">
                          <dt className="text-muted">Số tiền cần thanh toán</dt>
                          <dd className="m-0 flex items-center gap-2 font-bold text-brand text-sm tabular-nums">
                            <span>{formatPrice(order.totalAmount)}</span>
                            <button
                              type="button"
                              className="inline-flex items-center gap-1 px-2 py-0.5 text-[11px] font-medium rounded border border-[#dedee2] bg-[#fafafa] text-ink cursor-pointer hover:bg-[#f0f0f3] transition-colors"
                              onClick={() =>
                                void copyToClipboard(String(order.totalAmount), "amount")
                              }
                            >
                              {copiedKey === "amount" ? (
                                <>
                                  <CheckIcon width={11} height={11} strokeWidth={2.5} />
                                  Đã chép
                                </>
                              ) : (
                                "Sao chép"
                              )}
                            </button>
                          </dd>
                        </div>

                        <div className="flex flex-wrap items-center justify-between gap-2">
                          <dt className="text-muted">Cơ chế xác nhận</dt>
                          <dd className="m-0 text-ink font-medium">Tự động qua quét mã QR</dd>
                        </div>
                      </dl>

                      <p className="m-0 text-xs text-muted leading-relaxed">
                        Màn hình sẽ tự động cập nhật sang trạng thái{" "}
                        <strong className="text-ink">Đã thanh toán</strong> ngay sau khi quét mã (không cần chuyển tiền thật).
                      </p>

                      {showDemoPayButton && (
                        <div className="flex flex-wrap items-center gap-2.5 pt-1">
                          <button
                            type="button"
                            className="inline-flex items-center justify-center gap-2 px-3.5 py-2 text-xs font-semibold bg-ink text-white border-0 rounded-lg cursor-pointer hover:enabled:bg-brand disabled:opacity-60 disabled:cursor-not-allowed transition-colors"
                            onClick={handleSimulateScan}
                            disabled={isSimulating}
                          >
                            <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" aria-hidden="true">
                              <path d="M3 7V5a2 2 0 0 1 2-2h2" />
                              <path d="M17 3h2a2 2 0 0 1 2 2v2" />
                              <path d="M21 17v2a2 2 0 0 1-2 2h-2" />
                              <path d="M7 21H5a2 2 0 0 1-2-2v-2" />
                              <rect width="7" height="7" x="8.5" y="8.5" rx="1" />
                            </svg>
                            {isSimulating ? "Đang xử lý quét…" : "Thử nghiệm quét mã ngay (Test)"}
                          </button>
                        </div>
                      )}

                      {simError && (
                        <p className="m-0 text-[#dc2626] text-xs" role="alert">
                          {simError}
                        </p>
                      )}
                    </div>
                  </div>
                ) : (
                  <p className="p-3.5 rounded-lg bg-[#fff8f8] border border-[#f5c2c7] text-brand text-xs" role="status">
                    Đang tạo mã QR nhận diện…
                  </p>
                )}
              </section>
            )}

            {/* Shipping & Order Details Card */}
            <section className="p-5 sm:p-6 border border-[#e5e5e7] rounded-xl bg-white shadow-[0_1px_2px_rgba(0,0,0,0.03)]">
              <div className="flex flex-wrap items-center justify-between gap-2 pb-4 mb-4 border-b border-[#eeeeef]">
                <h2 className="m-0 text-[15px] font-semibold text-ink">
                  Thông tin đơn hàng &amp; giao nhận
                </h2>
                <button
                  type="button"
                  onClick={() => void copyToClipboard(order.orderCode, "header-code")}
                  className="inline-flex items-center gap-1.5 px-2.5 py-1 rounded-lg bg-[#fafafa] border border-[#e5e5e7] text-xs font-medium text-ink cursor-pointer hover:bg-[#f0f0f3] transition-colors"
                >
                  <span className="font-mono font-semibold">{order.orderCode}</span>
                  {copiedKey === "header-code" ? (
                    <CheckIcon width={12} height={12} strokeWidth={2.5} className="text-brand" />
                  ) : (
                    <svg width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" className="text-muted" aria-hidden="true">
                      <rect width="14" height="14" x="8" y="8" rx="2" ry="2" />
                      <path d="M4 16c-1.1 0-2-.9-2-2V4c0-1.1.9-2 2-2h10c1.1 0 2 .9 2 2" />
                    </svg>
                  )}
                </button>
              </div>

              <dl className="grid grid-cols-1 sm:grid-cols-2 gap-x-6 gap-y-4 m-0">
                <div className="min-w-0">
                  <dt className="text-xs text-muted mb-1">Người nhận</dt>
                  <dd className="m-0 text-[13px] font-semibold text-ink [overflow-wrap:anywhere]">
                    {order.recipientName}
                  </dd>
                </div>

                <div className="min-w-0">
                  <dt className="text-xs text-muted mb-1">Số điện thoại</dt>
                  <dd className="m-0 text-[13px] font-semibold text-ink tabular-nums">
                    {order.recipientPhone}
                  </dd>
                </div>

                <div className="sm:col-span-2 min-w-0">
                  <dt className="text-xs text-muted mb-1">Địa chỉ giao hàng</dt>
                  <dd className="m-0 text-[13px] font-medium text-ink [overflow-wrap:anywhere]">
                    {order.shippingAddress}
                  </dd>
                </div>

                <div className="min-w-0">
                  <dt className="text-xs text-muted mb-1">Phương thức thanh toán</dt>
                  <dd className="m-0 text-[13px] font-medium text-ink">
                    {isBanking
                      ? "Chuyển khoản (Quét mã QR tự động)"
                      : "Thanh toán khi nhận hàng (COD)"}
                  </dd>
                </div>

                <div className="min-w-0">
                  <dt className="text-xs text-muted mb-1">Trạng thái đơn hàng</dt>
                  <dd className="m-0 text-[13px] font-semibold text-ink">
                    {orderStatuses[order.status] ?? order.status}
                  </dd>
                </div>

                {formattedCreatedAt && (
                  <div className="min-w-0">
                    <dt className="text-xs text-muted mb-1">Thời gian đặt hàng</dt>
                    <dd className="m-0 text-[13px] font-medium text-ink tabular-nums">
                      {formattedCreatedAt}
                    </dd>
                  </div>
                )}

                {order.note && (
                  <div className="sm:col-span-2 min-w-0">
                    <dt className="text-xs text-muted mb-1">Ghi chú đơn hàng</dt>
                    <dd className="m-0 text-[13px] text-[#424245] bg-[#fafafa] border border-[#eeeeef] rounded-lg px-3 py-2 [overflow-wrap:anywhere]">
                      {order.note}
                    </dd>
                  </div>
                )}
              </dl>

              <div className="flex flex-col sm:flex-row items-center gap-3 pt-5 mt-5 border-t border-[#eeeeef]">
                <Link
                  href={`/orders?code=${encodeURIComponent(order.orderCode)}`}
                  className="inline-flex items-center justify-center gap-2 min-h-[40px] px-4 py-2 rounded-lg no-underline text-[13px] font-semibold bg-brand text-white hover:bg-brand-hover transition-colors w-full sm:w-auto"
                >
                  <span>Theo dõi đơn hàng</span>
                  <ArrowRightIcon width={14} height={14} />
                </Link>
                <Link
                  href="/products"
                  className="inline-flex items-center justify-center min-h-[40px] px-4 py-2 border border-[#dedee2] rounded-lg no-underline text-[13px] font-semibold bg-white text-ink hover:bg-[#f5f5f7] transition-colors w-full sm:w-auto"
                >
                  Tiếp tục mua sắm
                </Link>
              </div>
            </section>
          </div>

          {/* Right Column: Ordered Items + Payment Breakdown */}
          <aside className="min-w-0 p-5 border border-[#e5e5e7] rounded-xl bg-white shadow-[0_1px_2px_rgba(0,0,0,0.03)] lg:sticky lg:top-20">
            <div className="flex items-center justify-between gap-2 pb-3.5 mb-3.5 border-b border-[#eeeeef]">
              <h2 className="m-0 text-[15px] font-semibold text-ink">
                Chi tiết thanh toán
              </h2>
              {totalUnitCount > 0 && (
                <span className="text-xs text-muted font-medium">
                  ({totalUnitCount} sp)
                </span>
              )}
            </div>

            {order.items && order.items.length > 0 && (
              <div className="divide-y divide-[#f1f1f4] max-h-[250px] overflow-y-auto pr-1 mb-4">
                {order.items.map((it) => (
                  <div
                    key={it.orderItemId}
                    className="grid grid-cols-[44px_minmax(0,1fr)] gap-x-3 gap-y-0.5 items-start py-2.5 first:pt-0 last:pb-0"
                  >
                    <div className="row-span-2 w-11 h-11 rounded-lg overflow-hidden relative bg-[#f7f7f9] border border-[#eeeeef]">
                      {it.imageUrl ? (
                        <Image
                          src={it.imageUrl}
                          alt={it.productName}
                          fill
                          sizes="44px"
                          className="object-contain p-0.5 pointer-events-none"
                        />
                      ) : (
                        <div className="w-full h-full bg-[#eeeeee]" />
                      )}
                      <span className="absolute top-0.5 right-0.5 flex items-center justify-center min-w-[16px] h-4 px-1 rounded-full bg-ink text-white text-[9px] font-semibold pointer-events-none">
                        {it.quantity}
                      </span>
                    </div>

                    <div className="min-w-0 [overflow-wrap:anywhere]">
                      <div className="text-xs font-semibold leading-snug text-ink line-clamp-2">
                        {it.productName}
                      </div>
                      {it.variantName && (
                        <div className="mt-0.5 text-muted text-[11px] truncate">
                          {it.variantName}
                        </div>
                      )}
                    </div>

                    <div className="col-start-2 text-xs font-semibold text-ink tabular-nums">
                      {formatPrice(it.unitPrice * it.quantity)}
                    </div>
                  </div>
                ))}
              </div>
            )}

            <div className="mb-4">
              <span
                className={cn(
                  "inline-flex items-center gap-2 w-full px-3 py-2 border rounded-lg text-xs font-medium",
                  effectivePaid
                    ? "border-[#e5e5e7] bg-[#fafafa] text-ink"
                    : "border-[#f5c2c7] bg-[#fff8f8] text-brand",
                )}
              >
                <span
                  className={cn(
                    "w-2 h-2 rounded-full shrink-0",
                    effectivePaid ? "bg-ink" : "bg-brand",
                  )}
                  aria-hidden="true"
                />
                <span>
                  {effectivePaid
                    ? "Đã thanh toán (PAID)"
                    : isBanking
                      ? "Chờ quét mã QR thanh toán"
                      : "Thanh toán khi nhận hàng (COD)"}
                </span>
              </span>
            </div>

            <dl className="grid gap-2.5 pb-3.5 mb-3.5 border-b border-[#eeeeef] text-[13px] m-0">
              <div className="flex justify-between items-center text-[#55555b]">
                <dt>Tạm tính</dt>
                <dd className="m-0 tabular-nums text-ink font-medium">
                  {formatPrice(order.subtotalAmount)}
                </dd>
              </div>
              {(order.orderPromotionDiscountAmount ?? 0) > 0 && (
                <div className="flex justify-between items-center text-brand font-medium">
                  <dt>
                    Khuyến mãi hóa đơn{order.orderPromotionName ? ` (${order.orderPromotionName})` : ""}
                  </dt>
                  <dd className="m-0 tabular-nums">
                    −{formatPrice(order.orderPromotionDiscountAmount ?? 0)}
                  </dd>
                </div>
              )}
              {order.discountAmount > 0 && (
                <div className="flex justify-between items-center text-brand font-medium">
                  <dt>
                    Giảm giá{order.voucherCode ? ` (${order.voucherCode})` : ""}
                  </dt>
                  <dd className="m-0 tabular-nums">
                    −{formatPrice(order.discountAmount)}
                  </dd>
                </div>
              )}
              <div className="flex justify-between items-center text-[#55555b]">
                <dt>Phí vận chuyển</dt>
                <dd className="m-0 text-muted">Chưa tính phí</dd>
              </div>
            </dl>

            <div className="flex justify-between items-baseline mb-3">
              <span className="text-sm font-semibold text-ink">
                Tổng tiền đơn hàng
              </span>
              <span className="text-[1.25rem] font-bold text-ink tracking-[-0.02em] tabular-nums">
                {formatPrice(order.totalAmount)}
              </span>
            </div>

            <p className="m-0 text-muted text-[11px] leading-relaxed">
              {effectivePaid
                ? "Hệ thống đã xác nhận thanh toán cho đơn hàng này."
                : isBanking
                  ? "Vui lòng quét mã QR ở cột bên cạnh để hoàn tất thanh toán tức thì."
                  : "Đơn hàng sẽ được xác nhận và chuẩn bị giao tới địa chỉ của bạn."}
            </p>
          </aside>
        </div>

        <p className="mt-5 text-muted text-[11px]">
          Thông tin và trạng thái đơn hàng được đồng bộ trực tiếp từ hệ thống TechStoree.
        </p>
      </section>
    </main>
  );
}
