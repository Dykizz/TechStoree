"use client";

import Link from "next/link";
import { Suspense, useEffect, useMemo, useState } from "react";
import { useSearchParams } from "next/navigation";
import { useProtectedSession } from "@/lib/use-protected-session";
import { useCart } from "@/lib/context/CartContext";
import { useOrders } from "@/hooks/queries/useOrders";
import { useCancelOrder } from "@/hooks/mutations/useCancelOrder";
import {
  notifyOrderCancelled,
  notifyPaymentConfirmed,
} from "@/lib/customer-notifications";
import {
  fetchProductById,
} from "@/lib/products-client";
import type { Order, OrderItem } from "@/lib/types/order";
import { formatPrice } from "@/lib/products-client";
import { OrderReviewProvider } from "@/components/reviews/OrderReviewActions";
import Pagination from "@/components/ui/Pagination";
import { ArrowRightIcon } from "@/components/ui/icons";
import { ToastContainer, useToast } from "@/components/ui/Toast";
import OrderFilterBar from "@/components/orders/OrderFilterBar";
import OrderCard from "@/components/orders/OrderCard";
import CancelOrderModal from "@/components/orders/CancelOrderModal";

function OrdersContent() {
  const query = useSearchParams();
  const session = useProtectedSession();
  const { addItem, busy } = useCart();
  const [status, setStatus] = useState("");
  const [search, setSearch] = useState(query.get("code") || "");
  const [sortBy, setSortBy] = useState("created_desc");
  const [dateMode, setDateMode] = useState("all");
  const [exactDate, setExactDate] = useState("");
  const [fromDate, setFromDate] = useState("");
  const [toDate, setToDate] = useState("");
  const [page, setPage] = useState(1);
  const [actionId, setActionId] = useState("");
  const [cancelTarget, setCancelTarget] = useState<Order | null>(null);
  const { toasts, showToast, dismissToast } = useToast();

  const handleResetFilters = () => {
    setSortBy("created_desc");
    setDateMode("all");
    setExactDate("");
    setFromDate("");
    setToDate("");
    setSearch("");
    setPage(1);
  };

  const orderFilters = useMemo(() => {
    const params: Record<string, string> = {
      page: String(page),
      pageSize: "10",
    };
    if (status) params.status = status;
    if (search.trim()) params.search = search.trim();

    if (sortBy === "price_desc") {
      params.sortBy = "totalAmount";
      params.isAscending = "false";
    } else if (sortBy === "price_asc") {
      params.sortBy = "totalAmount";
      params.isAscending = "true";
    } else if (sortBy === "created_asc") {
      params.sortBy = "createdAt";
      params.isAscending = "true";
    } else {
      params.sortBy = "createdAt";
      params.isAscending = "false";
    }

    const todayStr = new Date().toISOString().split("T")[0];
    if (dateMode === "exact" && exactDate) {
      params.fromDate = exactDate;
      params.toDate = exactDate;
    } else if (dateMode === "from" && fromDate) {
      params.fromDate = fromDate;
      params.toDate = todayStr;
    } else if (dateMode === "range") {
      if (fromDate) params.fromDate = fromDate;
      if (toDate) params.toDate = toDate;
    } else if (dateMode === "today") {
      params.fromDate = todayStr;
      params.toDate = todayStr;
    } else if (dateMode === "7days") {
      const d7 = new Date();
      d7.setDate(d7.getDate() - 7);
      params.fromDate = d7.toISOString().split("T")[0];
      params.toDate = todayStr;
    } else if (dateMode === "30days") {
      const d30 = new Date();
      d30.setDate(d30.getDate() - 30);
      params.fromDate = d30.toISOString().split("T")[0];
      params.toDate = todayStr;
    }
    return params;
  }, [page, status, search, sortBy, dateMode, exactDate, fromDate, toDate]);

  const isEnabled = session.status === "ready";
  const {
    data: ordersData,
    isLoading: loading,
    error: queryError,
    refetch,
  } = useOrders(orderFilters, isEnabled);

  const orders = ordersData?.orders || [];
  const totalPages = ordersData?.totalPages || 1;
  const loadError = queryError
    ? (queryError as Error).message || "Không thể tải đơn hàng."
    : "";

  // Bắn thông báo nếu có cập nhật trạng thái đơn
  useEffect(() => {
    if (session.status === "ready" && ordersData?.orders) {
      const userId = session.user.userId;
      ordersData.orders.forEach((order: Order) => {
        notifyPaymentConfirmed(userId, order);
        notifyOrderCancelled(userId, order);
      });
    }
  }, [session, ordersData]);

  const { mutate: cancelOrder, isPending: isCancelling } = useCancelOrder();

  const handleCancelOrder = (order: Order) => {
    setCancelTarget(order);
  };

  const handleConfirmCancel = (reason: string) => {
    if (!cancelTarget || isCancelling) return;
    const order = cancelTarget;

    setActionId(order.orderId);
    cancelOrder(
      { orderId: order.orderId, reason },
      {
        onSuccess: () => {
          showToast({
            type: "success",
            message: `Đã hủy đơn hàng ${order.orderCode} thành công.`,
          });
          setActionId("");
          setCancelTarget(null);
        },
        onError: (e) => {
          showToast({
            type: "error",
            message: e.message || "Có lỗi khi hủy đơn hàng.",
            duration: 5000,
          });
          setActionId("");
          setCancelTarget(null);
        },
      }
    );
  };

  const handleReorder = async (item: OrderItem) => {
    setActionId(item.orderItemId);
    try {
      const product = await fetchProductById(item.productId);
      if (!product) throw new Error("Sản phẩm không tồn tại.");
      const variant = product.variants.find((v) => v.variantId === item.variantId);
      if (!variant) throw new Error("Biến thể không tồn tại.");
      if (variant.stockQuantity < 1) throw new Error("Sản phẩm tạm thời hết hàng.");

      const ok = await addItem(
        {
          productId: item.productId,
          productName: item.productName,
          variantId: item.variantId,
          variantName: item.variantName,
          attributes: variant.attributes,
          price: variant.promotion?.promotionalPrice || variant.price,
          imageUrl: item.imageUrl,
          stockQuantity: variant.stockQuantity,
        },
        1,
        true
      );
      if (ok) {
        showToast({
          type: "success",
          message: `Đã thêm "${item.productName}" vào giỏ hàng.`,
          actionLabel: "Xem giỏ hàng",
          actionHref: "/cart",
        });
      }
    } catch (e) {
      showToast({
        type: "error",
        message: e instanceof Error ? e.message : "Không thể mua lại sản phẩm.",
        duration: 5000,
      });
    } finally {
      setActionId("");
    }
  };

  return (
    <main className="min-h-[calc(100vh-68px)] bg-[#fbfbfb] px-4 py-8 pb-20 sm:px-6">
      <div className="max-w-[1020px] mx-auto">
        <div className="mb-6 flex flex-col md:flex-row md:items-end justify-between gap-4">
          <div>
            <p className="text-brand text-[10px] font-bold tracking-[.13em] leading-[1.7] uppercase">THEO DÕI MUA SẮM</p>
            <h1 className="text-2xl sm:text-[2.1rem] font-bold text-[#111111] mb-1.5 leading-tight">
              Đơn hàng của bạn<span className="text-brand">.</span>
            </h1>
            <p className="text-[#666666] text-[0.92rem]">
              Xem lịch sử đơn hàng, hành trình giao và quét mã chuyển khoản thanh toán mọi lúc.
            </p>
          </div>

          <div className="grid grid-cols-3 gap-2.5 shrink-0">
            <div className="bg-white border border-[#e5e7eb] rounded-xl px-3.5 py-2.5">
              <div className="text-[0.72rem] text-[#6b7280]">Đang hiển thị</div>
              <div className="text-base font-bold text-[#111827] tabular-nums mt-0.5">{orders.length} đơn</div>
            </div>
            <div className="bg-white border border-[#e5e7eb] rounded-xl px-3.5 py-2.5">
              <div className="text-[0.72rem] text-[#6b7280]">Đang xử lý</div>
              <div className="text-base font-bold text-[#2563eb] tabular-nums mt-0.5">
                {orders.filter((o) => o.status === "PENDING" || o.status === "CONFIRMED" || o.status === "SHIPPING").length}
              </div>
            </div>
            <div className="bg-white border border-[#e5e7eb] rounded-xl px-3.5 py-2.5">
              <div className="text-[0.72rem] text-[#6b7280]">Tổng trang này</div>
              <div className="text-base font-bold text-[#16a34a] tabular-nums mt-0.5">
                {formatPrice(
                  orders
                    .filter((o) => o.status !== "CANCELLED")
                    .reduce((sum, o) => sum + o.totalAmount, 0)
                )}
              </div>
            </div>
          </div>
        </div>

        <OrderFilterBar
          status={status}
          search={search}
          sortBy={sortBy}
          dateMode={dateMode}
          exactDate={exactDate}
          fromDate={fromDate}
          toDate={toDate}
          onStatusChange={(newStatus) => {
            setStatus(newStatus);
            setPage(1);
          }}
          onSearchChange={(newSearch) => {
            setSearch(newSearch);
            setPage(1);
          }}
          onSortByChange={(newSort) => {
            setSortBy(newSort);
            setPage(1);
          }}
          onDateModeChange={(newMode) => {
            setDateMode(newMode);
            setPage(1);
          }}
          onExactDateChange={(newExact) => {
            setExactDate(newExact);
            setPage(1);
          }}
          onFromDateChange={(newFrom) => {
            setFromDate(newFrom);
            setPage(1);
          }}
          onToDateChange={(newTo) => {
            setToDate(newTo);
            setPage(1);
          }}
          onResetFilters={handleResetFilters}
        />

        {loading ? (
          <div role="status" className="bg-white border border-[#ebebeb] rounded-[14px] p-10 sm:p-[60px_24px] text-center text-[#666666] flex flex-col items-center gap-3">
            Đang tải đơn hàng…
          </div>
        ) : loadError ? (
          <div role="alert" className="bg-white border border-[#fecdd3] rounded-[14px] p-8 text-center text-[#8b1926] flex flex-col items-center gap-3">
            <p className="m-0 font-medium">{loadError}</p>
            <button
              type="button"
              onClick={() => void refetch()}
              className="px-4 py-2 bg-[#fff0f1] border border-[#fecdd3] rounded-lg text-sm font-semibold text-[#8b1926] hover:bg-[#ffe4e6] cursor-pointer transition-colors"
            >
              Thử lại
            </button>
          </div>
        ) : !orders.length ? (
          <div className="bg-white border border-[#ebebeb] rounded-[14px] p-10 sm:p-[60px_24px] text-center text-[#666666] flex flex-col items-center gap-3 [&>h2]:text-[1.05rem] [&>h2]:font-semibold [&>h2]:text-[#222222] [&>h2]:m-0 [&>p]:text-[0.88rem] [&>p]:text-[#777777] [&>p]:max-w-[420px] [&>p]:m-0 [&>a]:inline-block [&>a]:mt-2 [&>a]:bg-[#111111] [&>a]:text-white [&>a]:px-[22px] [&>a]:py-2.5 [&>a]:rounded-lg [&>a]:no-underline [&>a]:text-[0.88rem] [&>a]:font-semibold [&>a]:hover:bg-brand [&>a]:transition-colors [&>a]:duration-200">
            <h2>Chưa có đơn hàng phù hợp</h2>
            <p>
              Đơn hàng sẽ xuất hiện ở đây sau khi bạn đặt hàng hoặc khớp bộ
              lọc.
            </p>
            <Link href="/products" className="!inline-flex items-center gap-1.5">
              <span>Khám phá sản phẩm</span>
              <ArrowRightIcon className="w-4 h-4 shrink-0" />
            </Link>
          </div>
        ) : (
          !queryError && (
            <OrderReviewProvider itemIds={orders.filter((order) => order.status === "DELIVERED").flatMap((order) => order.items.map((item) => String(item.orderItemId)))}>
              <div className="flex flex-col gap-5">
                {orders.map((order) => (
                  <OrderCard
                    key={order.orderId}
                    order={order}
                    busy={busy}
                    actionId={actionId}
                    onReorder={handleReorder}
                    onCancel={handleCancelOrder}
                    onCopyCode={(code) => {
                      showToast({
                        type: "info",
                        message: `Đã sao chép mã đơn ${code}`,
                        duration: 2500,
                      });
                    }}
                  />
                ))}
              </div>
            </OrderReviewProvider>
          )
        )}

        {!loading && !queryError && (
          <Pagination
            currentPage={page}
            totalPages={totalPages}
            onPageChange={setPage}
          />
        )}
      </div>

      <CancelOrderModal
        open={Boolean(cancelTarget)}
        orderCode={cancelTarget?.orderCode ?? ""}
        isSubmitting={isCancelling}
        onClose={() => setCancelTarget(null)}
        onConfirm={handleConfirmCancel}
      />

      <ToastContainer toasts={toasts} onDismiss={dismissToast} />
    </main>
  );
}

export default function OrdersPage() {
  return (
    <Suspense
      fallback={
        <div style={{ padding: "40px", textAlign: "center" }}>
          Đang tải trang đơn hàng…
        </div>
      }
    >
      <OrdersContent />
    </Suspense>
  );
}
