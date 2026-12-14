"use client";

import Image from "next/image";
import Link from "next/link";
import { Suspense, useEffect, useMemo, useRef, useState } from "react";
import { useSearchParams } from "next/navigation";
import { useCart } from "@/lib/context/CartContext";
import { useProtectedSession } from "@/lib/use-protected-session";
import { useProfile } from "@/hooks/queries/useProfile";
import { useCheckoutOrder } from "@/hooks/mutations/useCheckoutOrder";
import { ArrowLeftIcon } from "@/components/ui/icons";
import {
  mapOrder,
  previewCheckoutApi,
  type CheckoutPreviewResponse,
} from "@/lib/orders-api";
import {
  publishNotification,
} from "@/lib/customer-notifications";
import { formatPrice } from "@/lib/products-client";
import { Order, PaymentMethod } from "@/lib/types/order";
import CustomSelect from "@/components/ui/CustomSelect";
import CheckoutSteps from "./CheckoutSteps";
import OrderConfirmation from "./OrderConfirmation";
import { cn } from "@/lib/utils";

const PROVINCES = [
  "TP. Hồ Chí Minh",
  "Hà Nội",
  "Đà Nẵng",
  "Hải Phòng",
  "Cần Thơ",
  "Bình Dương",
  "Đồng Nai",
  "Quảng Ninh",
  "Khánh Hòa",
  "Thừa Thiên Huế",
  "Tỉnh / Thành khác",
];

const SUPPORTED_BANKS = [
  { bin: "970422", shortName: "MBBank", name: "MBBank (Ngân hàng TMCP Quân Đội)" },
  { bin: "970436", shortName: "Vietcombank", name: "Vietcombank (Ngân hàng Ngoại Thương)" },
  { bin: "970407", shortName: "Techcombank", name: "Techcombank (Ngân hàng Kỹ Thương)" },
  { bin: "970416", shortName: "ACB", name: "ACB (Ngân hàng Á Châu)" },
  { bin: "970432", shortName: "VPBank", name: "VPBank (Ngân hàng Việt Nam Thịnh Vượng)" },
  { bin: "970423", shortName: "TPBank", name: "TPBank (Ngân hàng Tiên Phong)" },
  { bin: "970418", shortName: "BIDV", name: "BIDV (Ngân hàng Đầu tư & Phát triển)" },
  { bin: "970415", shortName: "VietinBank", name: "VietinBank (Ngân hàng Công Thương)" },
  { bin: "970403", shortName: "Sacombank", name: "Sacombank (Ngân hàng Sài Gòn Thương Tín)" },
  { bin: "970448", shortName: "OCB", name: "OCB (Ngân hàng Phương Đông)" },
];

interface MyVoucherItem {
  userVoucherId: number;
  voucherId: number;
  code: string;
  title: string;
  description?: string | null;
  discountType: "PERCENTAGE" | "FIXED_AMOUNT";
  discountValue: number;
  minOrderValue: number;
  maxDiscountAmount?: number | null;
  startDate: string;
  endDate: string;
  assignedType?: string;
  isUsed: boolean;
  isUsable: boolean;
}

function CheckoutContent() {
  const searchParams = useSearchParams();
  const orderIdParam = searchParams.get("orderId");
  const orderCodeParam = searchParams.get("orderCode") || searchParams.get("code");
  const modeParam = searchParams.get("mode");
  const rawVariantId = Number(searchParams.get("variantId"));
  const rawQty = Number(searchParams.get("qty"));
  const cartItemIdsParam = searchParams.get("cartItemIds");
  const voucherParam = (searchParams.get("voucher") || "").trim().toUpperCase();
  const isBuyNow =
    modeParam === "buy-now" &&
    Number.isSafeInteger(rawVariantId) &&
    rawVariantId > 0 &&
    !orderIdParam &&
    !orderCodeParam;
  const selectedCartItemIds = useMemo(() => {
    if (isBuyNow || orderIdParam || orderCodeParam || !cartItemIdsParam) {
      return [];
    }
    const ids = new Set<number>();
    for (const part of cartItemIdsParam.split(",")) {
      const id = Number(part.trim());
      if (Number.isSafeInteger(id) && id > 0) ids.add(id);
    }
    return Array.from(ids);
  }, [isBuyNow, orderIdParam, orderCodeParam, cartItemIdsParam]);
  const isPartialCart = !isBuyNow && selectedCartItemIds.length > 0;
  const useServerPreview = isBuyNow || isPartialCart;
  const initialBuyNowQty =
    Number.isSafeInteger(rawQty) && rawQty > 0 ? rawQty : 1;

  const session = useProtectedSession();
  const {
    items,
    totalPrice,
    appliedVoucher,
    discountAmount,
    finalPrice,
    refreshCart,
    busy,
    error: cartError,
    applyVoucher,
    removeVoucher,
  } = useCart();
  const { mutateAsync: checkoutOrderMutation } = useCheckoutOrder();

  const [myVouchers, setMyVouchers] = useState<MyVoucherItem[]>([]);
  const [loadingVouchers, setLoadingVouchers] = useState(false);
  const [voucherInput, setVoucherInput] = useState("");
  const [voucherError, setVoucherError] = useState("");
  const [applyingVoucher, setApplyingVoucher] = useState(false);

  const [recipientName, setRecipientName] = useState("");
  const [recipientPhone, setRecipientPhone] = useState("");
  const [province, setProvince] = useState("TP. Hồ Chí Minh");
  const [shippingAddress, setShippingAddress] = useState("");
  const [note, setNote] = useState("");
  const [paymentMethod, setPaymentMethod] = useState<PaymentMethod>("COD");
  const [selectedBankBin, setSelectedBankBin] = useState<string>(
    process.env.NEXT_PUBLIC_BANK_BIN || "970422",
  );
  const [bankAccount] = useState<string>(
    process.env.NEXT_PUBLIC_BANK_ACCOUNT || "0372933562",
  );
  const [bankAccountName] = useState<string>(
    process.env.NEXT_PUBLIC_BANK_ACCOUNT_NAME || "NGUYEN HONG SON",
  );
  const [errors, setErrors] = useState<Record<string, string>>({});
  const [isSubmitting, setIsSubmitting] = useState(false);
  const [createdOrder, setCreatedOrder] = useState<Order | null>(null);
  const [loadingOrder, setLoadingOrder] = useState<boolean>(
    !!(orderIdParam || orderCodeParam),
  );
  const [orderError, setOrderError] = useState<string>("");
  const [buyNowQty, setBuyNowQty] = useState<number>(initialBuyNowQty);
  const [buyNowQtyInput, setBuyNowQtyInput] = useState<string>(
    String(initialBuyNowQty),
  );
  const [serverVoucherCode, setServerVoucherCode] = useState<string>(
    () => (useServerPreview ? voucherParam : "")
  );
  const [serverPreview, setServerPreview] =
    useState<CheckoutPreviewResponse | null>(null);
  const [loadingPreview, setLoadingPreview] =
    useState<boolean>(useServerPreview);
  const [previewError, setPreviewError] = useState<string>("");
  const submitting = useRef(false);

  const [prevBuyNowParams, setPrevBuyNowParams] = useState({
    rawVariantId,
    initialBuyNowQty,
  });
  if (
    prevBuyNowParams.rawVariantId !== rawVariantId ||
    prevBuyNowParams.initialBuyNowQty !== initialBuyNowQty
  ) {
    setPrevBuyNowParams({ rawVariantId, initialBuyNowQty });
    setBuyNowQty(initialBuyNowQty);
    setBuyNowQtyInput(String(initialBuyNowQty));
  }

  // Tải tạm tính trực tiếp từ server khi Mua ngay hoặc chọn một phần Giỏ hàng
  useEffect(() => {
    if (!useServerPreview || session.status !== "ready" || createdOrder) return;

    let active = true;
    async function loadServerPreview() {
      setLoadingPreview(true);
      setPreviewError("");
      try {
        const preview = await previewCheckoutApi({
          directItem: isBuyNow
            ? { variantId: rawVariantId, quantity: buyNowQty }
            : undefined,
          cartItemIds: isPartialCart ? selectedCartItemIds : undefined,
          voucherCode: serverVoucherCode || undefined,
        });
        if (!active) return;

        setServerPreview(preview);
        if (serverVoucherCode && !preview.isVoucherApplied) {
          setServerVoucherCode("");
          setVoucherError(
            preview.voucherMessage || "Mã giảm giá không đủ điều kiện áp dụng."
          );
        }
      } catch (err: unknown) {
        if (!active) return;
        setPreviewError(
          err instanceof Error
            ? err.message
            : "Không thể tải thông tin sản phẩm thanh toán."
        );
      } finally {
        if (active) setLoadingPreview(false);
      }
    }

    void loadServerPreview();
    return () => {
      active = false;
    };
  }, [
    useServerPreview,
    isBuyNow,
    isPartialCart,
    selectedCartItemIds,
    session.status,
    createdOrder,
    rawVariantId,
    buyNowQty,
    serverVoucherCode,
  ]);

  // Tải thông tin đơn hàng nếu có orderId hoặc orderCode trên URL
  useEffect(() => {
    if (!orderIdParam && !orderCodeParam) return;
    if (session.status !== "ready") return;

    let active = true;
    async function loadExistingOrder() {
      setLoadingOrder(true);
      setOrderError("");
      try {
        const url = orderIdParam
          ? `/api/orders/${orderIdParam}`
          : `/api/orders/code/${encodeURIComponent(orderCodeParam!)}`;

        const res = await fetch(url, { cache: "no-store" });
        const result = await res.json();
        if (!res.ok || !result.success || !result.data) {
          throw new Error(result.message || "Không tìm thấy thông tin đơn hàng.");
        }
        if (active) {
          const order = mapOrder(result.data);
          setCreatedOrder(order);
        }
      } catch (err: unknown) {
        if (active) {
          setOrderError(
            err instanceof Error ? err.message : "Lỗi khi tải thông tin đơn hàng.",
          );
        }
      } finally {
        if (active) setLoadingOrder(false);
      }
    }

    void loadExistingOrder();

    return () => {
      active = false;
    };
  }, [orderIdParam, orderCodeParam, session.status]);

  const activeBank =
    SUPPORTED_BANKS.find((b) => b.bin === selectedBankBin) || SUPPORTED_BANKS[0];

  const checkoutItems = useServerPreview
    ? (serverPreview?.items ?? []).map((it) => ({
        key: `${it.cartItemId || "direct"}-${it.variantId}`,
        productId: it.productId,
        variantId: it.variantId,
        productName: it.productName,
        variantName: it.variantName,
        imageUrl: it.imageUrl,
        unitPrice: it.unitPrice,
        quantity: it.quantity,
        stockQuantity: it.stockQuantity,
        totalPrice: it.totalPrice,
      }))
    : items.map((it) => ({
        key: it.cartItemId,
        productId: it.productId,
        variantId: it.variantId,
        productName: it.productName,
        variantName: it.variantName,
        imageUrl: it.imageUrl,
        unitPrice: it.price,
        quantity: it.quantity,
        stockQuantity: it.stockQuantity,
        totalPrice: it.price * it.quantity,
      }));

  const effectiveSubtotal = useServerPreview
    ? (serverPreview?.subtotalAmount ?? 0)
    : totalPrice;
  const effectiveOrderPromoDiscount = useServerPreview
    ? (serverPreview?.orderPromotionDiscountAmount ?? 0)
    : 0;
  const effectiveOrderPromoName = useServerPreview
    ? serverPreview?.orderPromotionName
    : null;
  const effectiveDiscount = useServerPreview
    ? (serverPreview?.voucherDiscountAmount ?? 0)
    : discountAmount;
  const effectiveFinalPrice = useServerPreview
    ? (serverPreview?.totalAmount ?? 0)
    : finalPrice;
  const effectiveAppliedVoucher = useServerPreview
    ? serverPreview?.isVoucherApplied && serverPreview.voucherCode
      ? {
          code: serverPreview.voucherCode,
          title: serverPreview.voucherTitle || serverPreview.voucherCode,
        }
      : null
    : appliedVoucher;

  const shippingFee = 0;
  const grandTotal = effectiveFinalPrice + shippingFee;

  // Load My Vouchers from customer wallet + public store vouchers
  useEffect(() => {
    if (session.status !== "ready") return;
    let active = true;

    async function loadMyVouchers() {
      setLoadingVouchers(true);
      try {
        const [walletRes, availableRes] = await Promise.all([
          fetch("/api/vouchers/my-wallet?status=USABLE", { cache: "no-store" }),
          fetch("/api/vouchers/available", { cache: "no-store" }),
        ]);
        if (!active) return;

        const walletResult = await walletRes.json().catch(() => ({ success: false, data: [] }));
        const availableResult = await availableRes.json().catch(() => ({ success: false, data: [] }));

        const walletList: MyVoucherItem[] =
          walletRes.ok && walletResult.success && Array.isArray(walletResult.data)
            ? (walletResult.data as MyVoucherItem[]).filter((v) => v.isUsable && !v.isUsed)
            : [];

        const seenVoucherIds = new Set(walletList.map((v) => v.voucherId));
        const storeList: MyVoucherItem[] =
          availableRes.ok && availableResult.success && Array.isArray(availableResult.data)
            ? (availableResult.data as Array<Record<string, unknown>>)
                .filter((raw) => !seenVoucherIds.has(Number(raw.voucherId)))
                .map((raw) => ({
                  userVoucherId: -Number(raw.voucherId),
                  voucherId: Number(raw.voucherId),
                  code: String(raw.code ?? ""),
                  title: String(raw.title ?? raw.code ?? ""),
                  discountType:
                    raw.discountType === "PERCENTAGE" ? "PERCENTAGE" : "FIXED_AMOUNT",
                  discountValue: Number(raw.discountValue ?? 0),
                  minOrderValue: Number(raw.minOrderValue ?? 0),
                  maxDiscountAmount:
                    raw.maxDiscountAmount != null ? Number(raw.maxDiscountAmount) : null,
                  startDate: String(raw.startDate ?? ""),
                  endDate: String(raw.endDate ?? ""),
                  assignedType: "STORE_PUBLIC",
                  isUsed: false,
                  isUsable: true,
                }))
            : [];

        setMyVouchers([...walletList, ...storeList]);
      } catch {
        // Silently continue
      } finally {
        if (active) setLoadingVouchers(false);
      }
    }

    void loadMyVouchers();

    return () => {
      active = false;
    };
  }, [session.status]);

  const handleApplyVoucherCode = async (code: string) => {
    if (!code.trim() || applyingVoucher) return;
    setApplyingVoucher(true);
    setVoucherError("");
    try {
      const cleanCode = code.trim();
      if (useServerPreview) {
        const preview = await previewCheckoutApi({
          directItem: isBuyNow
            ? { variantId: rawVariantId, quantity: buyNowQty }
            : undefined,
          cartItemIds: isPartialCart ? selectedCartItemIds : undefined,
          voucherCode: cleanCode,
        });
        if (preview.isVoucherApplied) {
          setServerPreview(preview);
          setServerVoucherCode(preview.voucherCode || cleanCode);
          setVoucherInput("");
        } else {
          setVoucherError(
            preview.voucherMessage || "Mã giảm giá không hợp lệ cho đơn hàng này."
          );
        }
      } else {
        const res = await applyVoucher(cleanCode);
        if (!res.success) {
          setVoucherError(res.message);
        } else {
          setVoucherInput("");
        }
      }
    } catch {
      setVoucherError("Không thể áp dụng mã giảm giá.");
    } finally {
      setApplyingVoucher(false);
    }
  };

  const handleRemoveVoucher = () => {
    if (useServerPreview) {
      setServerVoucherCode("");
    } else {
      removeVoucher();
    }
    setVoucherError("");
  };

  const handleBuyNowQtyChange = (nextQty: number, maxStock?: number) => {
    const upperBound = maxStock && maxStock > 0 ? maxStock : nextQty;
    const clamped = Math.max(1, Math.min(nextQty, upperBound));
    setBuyNowQty(clamped);
    setBuyNowQtyInput(String(clamped));
    if (typeof window !== "undefined") {
      const params = new URLSearchParams(window.location.search);
      params.set("qty", String(clamped));
      window.history.replaceState(null, "", `/checkout?${params.toString()}`);
    }
  };

  const commitBuyNowQty = (maxStock: number) => {
    const parsed = Number.parseInt(buyNowQtyInput, 10);
    if (!Number.isFinite(parsed)) {
      setBuyNowQtyInput(String(buyNowQty));
      return;
    }
    handleBuyNowQtyChange(parsed, maxStock);
  };

  // Auto-fill logged in user info
  const [syncedUser, setSyncedUser] = useState(false);
  if (!syncedUser && session.status === "ready" && session.user) {
    setSyncedUser(true);
    const u = session.user;
    if (u.fullName || u.username) {
      setRecipientName((prev) => prev || u.fullName || u.username);
    }
    if (u.phone) {
      setRecipientPhone((prev) => prev || u.phone?.trim() || "");
    }
    if (u.address) {
      setShippingAddress((prev) => prev || u.address?.trim() || "");
    }
  }

  // Sync fresh profile asynchronously via TanStack Query without cascading render
  const isSessionReady = session.status === "ready";
  const { data: userProfile } = useProfile(isSessionReady);
  const [syncedProfile, setSyncedProfile] = useState<typeof userProfile | null>(null);
  if (userProfile && userProfile !== syncedProfile) {
    setSyncedProfile(userProfile);
    if (userProfile.fullName || userProfile.username) {
      setRecipientName((prev) => prev || userProfile.fullName || userProfile.username);
    }
    if (userProfile.phone) {
      setRecipientPhone((prev) => prev || userProfile.phone?.trim() || "");
    }
    if (userProfile.address) {
      setShippingAddress((prev) => prev || userProfile.address?.trim() || "");
    }
  }

  const validate = () => {
    const errs: Record<string, string> = {};
    if (!recipientName.trim()) {
      errs.recipientName = "Vui lòng nhập họ tên người nhận";
    }
    if (!recipientPhone.trim()) {
      errs.recipientPhone = "Vui lòng nhập số điện thoại";
    } else if (!/^(0[3|5|7|8|9])+([0-9]{8})$/.test(recipientPhone.trim())) {
      errs.recipientPhone = "Số điện thoại không đúng định dạng VN (10 số)";
    }
    if (!shippingAddress.trim()) {
      errs.shippingAddress = "Vui lòng nhập địa chỉ giao hàng";
    }
    setErrors(errs);
    const firstInvalidKey = Object.keys(errs)[0];
    if (firstInvalidKey && typeof document !== "undefined") {
      const target = document.getElementById(firstInvalidKey);
      target?.focus();
      target?.scrollIntoView({ behavior: "smooth", block: "center" });
    }
    return Object.keys(errs).length === 0;
  };

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!validate()) return;
    if (checkoutItems.length === 0) return;
    if (submitting.current) return;

    submitting.current = true;
    setIsSubmitting(true);

    try {
      const fullAddress = `${shippingAddress.trim()}, ${province}`;
      const backendCartIds = isBuyNow
        ? undefined
        : isPartialCart
          ? selectedCartItemIds
          : items
              .map((item) => Number(item.backendCartItemId))
              .filter((id) => !Number.isNaN(id) && id > 0);

      let formattedNotes = note.trim();
      if (paymentMethod === "BANKING") {
        const bankTag = `[VIETQR | ${activeBank.shortName} - STK: ${bankAccount.trim()} - ${bankAccountName.trim().toUpperCase()}]`;
        formattedNotes = formattedNotes ? `${bankTag} ${formattedNotes}` : bankTag;
      }

      const backendOrder = await checkoutOrderMutation({
        receiverName: recipientName.trim(),
        receiverPhone: recipientPhone.replace(/[\s.-]/g, ""),
        shippingAddress: fullAddress,
        notes: formattedNotes ? formattedNotes.slice(0, 500) : undefined,
        paymentMethod: paymentMethod === "BANKING" ? "BANK_TRANSFER" : "COD",
        voucherCode: effectiveAppliedVoucher?.code || undefined,
        cartItemIds: backendCartIds,
        directItem: isBuyNow
          ? { variantId: rawVariantId, quantity: buyNowQty }
          : undefined,
      });

      const order = mapOrder(backendOrder);
      setCreatedOrder(order);

      if (session.status === "ready") {
        publishNotification(session.user.userId, {
          id: `order-placed:${order.orderId}`,
          kind: "order",
          title: "Đặt hàng thành công",
          message: `Đơn hàng ${order.orderCode} đã được tạo với tổng giá trị ${formatPrice(order.totalAmount)}.`,
          href: "/orders",
        });
      }

      if (!isBuyNow) {
        await refreshCart();
      }
    } catch (err: unknown) {
      alert(err instanceof Error ? err.message : "Đã có lỗi xảy ra");
    } finally {
      submitting.current = false;
      setIsSubmitting(false);
    }
  };

  if (loadingOrder) {
    return (
      <main className="min-h-[calc(100vh-68px)] px-4 py-6 pb-16 sm:px-6 bg-[#f5f5f7] text-ink leading-[1.55]">
        <div className="max-w-[1200px] mx-auto min-w-0" role="status">
          <p className="text-sm text-muted">Đang tải thông tin đơn hàng…</p>
        </div>
      </main>
    );
  }

  if (orderError) {
    return (
      <main className="min-h-[calc(100vh-68px)] px-4 py-6 pb-16 sm:px-6 bg-[#f5f5f7] text-ink leading-[1.55]">
        <div className="max-w-[1200px] mx-auto min-w-0 bg-white border border-[#e5e5e7] rounded-xl p-6" role="alert">
          <p className="text-[#a11929] text-sm mb-3">{orderError}</p>
          <Link href="/orders" className="inline-flex items-center gap-1.5 text-brand text-xs font-medium hover:underline no-underline">
            <ArrowLeftIcon className="w-3.5 h-3.5 shrink-0" />
            <span>Quay lại danh sách đơn hàng</span>
          </Link>
        </div>
      </main>
    );
  }

  if (createdOrder) {
    return <OrderConfirmation order={createdOrder} />;
  }

  if (useServerPreview && loadingPreview && !serverPreview) {
    return (
      <main className="min-h-[calc(100vh-68px)] px-4 py-6 pb-16 sm:px-6 bg-[#f5f5f7] text-ink leading-[1.55]">
        <div className="max-w-[1200px] mx-auto min-w-0" role="status">
          <p className="text-sm text-muted">Đang chuẩn bị thông tin thanh toán…</p>
        </div>
      </main>
    );
  }

  if (useServerPreview && previewError && !serverPreview) {
    return (
      <main className="min-h-[calc(100vh-68px)] px-4 py-6 pb-16 sm:px-6 bg-[#f5f5f7] text-ink leading-[1.55]">
        <div className="max-w-[1200px] mx-auto min-w-0 bg-white border border-[#e5e5e7] rounded-xl p-6" role="alert">
          <Link
            href={isBuyNow ? "/products" : "/cart"}
            className="inline-flex items-center gap-1.5 mb-4 text-muted text-xs font-medium hover:text-brand transition-colors no-underline"
          >
            <ArrowLeftIcon className="w-3.5 h-3.5 shrink-0" />
            <span>{isBuyNow ? "Quay lại sản phẩm" : "Quay lại giỏ hàng"}</span>
          </Link>
          <h1 className="text-xl font-semibold tracking-[-0.02em] mb-2">
            Không thể chuẩn bị đơn hàng
          </h1>
          <p className="text-[#a11929] text-sm leading-relaxed">{previewError}</p>
          <Link
            href={isBuyNow ? "/products" : "/cart"}
            className="inline-flex items-center mt-4 px-4 py-2.5 rounded-lg bg-brand text-white text-xs font-semibold hover:bg-brand-hover transition-colors no-underline"
          >
            {isBuyNow ? "Khám phá sản phẩm khác" : "Quay lại giỏ hàng"}
          </Link>
        </div>
      </main>
    );
  }

  if (!useServerPreview && items.length === 0) {
    return (
      <main className="min-h-[calc(100vh-68px)] px-4 py-6 pb-16 sm:px-6 bg-[#f5f5f7] text-ink leading-[1.55]">
        <div className="max-w-[1200px] mx-auto min-w-0 bg-white border border-[#e5e5e7] rounded-xl p-6">
          <Link
            href="/cart"
            className="inline-flex items-center gap-1.5 mb-4 text-muted text-xs font-medium hover:text-brand transition-colors no-underline"
          >
            <ArrowLeftIcon className="w-3.5 h-3.5 shrink-0" />
            <span>Quay lại giỏ hàng</span>
          </Link>
          <h1 className="text-xl font-semibold tracking-[-0.02em] mb-2">
            Giỏ hàng trống
          </h1>
          <p className="text-muted text-sm leading-relaxed">
            Bạn chưa có sản phẩm nào trong giỏ để thực hiện thanh toán.
          </p>
          <Link
            href="/products"
            className="inline-flex items-center mt-4 px-4 py-2.5 rounded-lg bg-ink text-white text-xs font-semibold hover:bg-brand transition-colors no-underline"
          >
            Tiếp tục mua sắm
          </Link>
        </div>
      </main>
    );
  }

  const backHref =
    isBuyNow && checkoutItems[0]?.productId
      ? `/products/${checkoutItems[0].productId}`
      : isBuyNow
        ? "/products"
        : "/cart";
  const totalUnitCount = checkoutItems.reduce((sum, it) => sum + it.quantity, 0);

  return (
    <main className="min-h-[calc(100vh-68px)] px-4 py-5 pb-16 sm:px-6 sm:py-6 sm:pb-20 bg-[#f5f5f7] text-ink leading-[1.5]">
      <div className="max-w-[1200px] mx-auto min-w-0">
        {/* Page Header + Steps Bar */}
        <header className="mb-5">
          <div className="flex flex-wrap items-center justify-between gap-3 mb-3.5">
            <div className="flex flex-wrap items-center gap-3 min-w-0">
              <Link
                href={backHref}
                className="inline-flex items-center gap-1.5 text-xs font-medium text-muted no-underline transition-colors hover:text-brand"
              >
                <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" aria-hidden="true">
                  <path d="m15 18-6-6 6-6" />
                </svg>
                <span>{isBuyNow ? "Quay lại sản phẩm" : "Quay lại giỏ hàng"}</span>
              </Link>

              <span className="h-3.5 w-px bg-[#d4d4d8]" aria-hidden="true" />

              <h1 className="m-0 text-[1.25rem] sm:text-[1.4rem] font-semibold tracking-[-0.02em] text-ink">
                Thanh toán đơn hàng
              </h1>
            </div>
          </div>

          <CheckoutSteps currentStep={2} isBuyNow={isBuyNow} />
        </header>

        <form onSubmit={handleSubmit} noValidate>
          <div
            className={cn(
              "grid grid-cols-1 lg:grid-cols-[minmax(0,1fr)_380px] gap-6 items-start transition-all duration-200",
              isSubmitting && "opacity-70 translate-y-0.5"
            )}
          >
            {/* Left Column: Shipping + Payment */}
            <div className="min-w-0 p-5 sm:p-6 border border-[#e5e5e7] rounded-xl bg-white shadow-[0_1px_2px_rgba(0,0,0,0.03)]">
              <div className="flex items-center gap-2.5 mb-4">
                <span className="inline-flex flex-none w-6 h-6 items-center justify-center rounded-full bg-[#1d1d1f] text-white text-[11px] font-semibold">
                  1
                </span>
                <h2 className="m-0 text-[15px] font-semibold text-ink">
                  Thông tin giao hàng
                </h2>
              </div>

              <div className="grid gap-4">
                <div className="grid grid-cols-1 sm:grid-cols-2 gap-4 items-start">
                  <div className="flex flex-col gap-1.5 min-w-0">
                    <label className="text-[#424245] text-xs font-semibold" htmlFor="recipientName">
                      Họ và tên <span className="text-brand">*</span>
                    </label>
                    <input
                      id="recipientName"
                      type="text"
                      disabled={isSubmitting}
                      placeholder="Nguyễn Văn A"
                      value={recipientName}
                      aria-invalid={!!errors.recipientName}
                      aria-describedby={errors.recipientName ? "recipientName-error" : undefined}
                      onChange={(e) => {
                        setRecipientName(e.target.value);
                        if (errors.recipientName) {
                          setErrors((prev) => ({ ...prev, recipientName: "" }));
                        }
                      }}
                      className={cn(
                        "w-full min-w-0 h-10 px-3 border rounded-lg bg-white text-ink text-sm transition-all placeholder:text-[#909098] focus:border-brand focus:shadow-[0_0_0_3px_rgba(189,32,45,0.12)] focus:outline-none focus-visible:outline-none",
                        errors.recipientName ? "border-brand" : "border-[#dedee2]"
                      )}
                    />
                    {errors.recipientName && (
                      <span id="recipientName-error" className="text-[#a11929] text-xs" role="alert">
                        {errors.recipientName}
                      </span>
                    )}
                  </div>

                  <div className="flex flex-col gap-1.5 min-w-0">
                    <label className="text-[#424245] text-xs font-semibold" htmlFor="recipientPhone">
                      Số điện thoại <span className="text-brand">*</span>
                    </label>
                    <input
                      id="recipientPhone"
                      type="tel"
                      disabled={isSubmitting}
                      placeholder="0901234567"
                      value={recipientPhone}
                      aria-invalid={!!errors.recipientPhone}
                      aria-describedby={errors.recipientPhone ? "recipientPhone-error" : undefined}
                      onChange={(e) => {
                        setRecipientPhone(e.target.value);
                        if (errors.recipientPhone) {
                          setErrors((prev) => ({ ...prev, recipientPhone: "" }));
                        }
                      }}
                      className={cn(
                        "w-full min-w-0 h-10 px-3 border rounded-lg bg-white text-ink text-sm transition-all placeholder:text-[#909098] focus:border-brand focus:shadow-[0_0_0_3px_rgba(189,32,45,0.12)] focus:outline-none focus-visible:outline-none",
                        errors.recipientPhone ? "border-brand" : "border-[#dedee2]"
                      )}
                    />
                    {errors.recipientPhone && (
                      <span id="recipientPhone-error" className="text-[#a11929] text-xs" role="alert">
                        {errors.recipientPhone}
                      </span>
                    )}
                  </div>
                </div>

                <div className="grid grid-cols-1 sm:grid-cols-[210px_minmax(0,1fr)] gap-4 items-start">
                  <div className="flex flex-col gap-1.5 min-w-0">
                    <label className="text-[#424245] text-xs font-semibold" htmlFor="province">
                      Tỉnh / Thành phố <span className="text-brand">*</span>
                    </label>
                    <CustomSelect
                      id="province"
                      disabled={isSubmitting}
                      value={province}
                      onChange={setProvince}
                      ariaLabel="Chọn tỉnh hoặc thành phố"
                      options={PROVINCES.map((p) => ({ value: p, label: p }))}
                    />
                  </div>

                  <div className="flex flex-col gap-1.5 min-w-0">
                    <label className="text-[#424245] text-xs font-semibold" htmlFor="shippingAddress">
                      Địa chỉ chi tiết <span className="text-brand">*</span>
                    </label>
                    <input
                      id="shippingAddress"
                      type="text"
                      disabled={isSubmitting}
                      placeholder="Số nhà, đường, phường/xã, quận/huyện"
                      value={shippingAddress}
                      aria-invalid={!!errors.shippingAddress}
                      aria-describedby={errors.shippingAddress ? "shippingAddress-error" : undefined}
                      onChange={(e) => {
                        setShippingAddress(e.target.value);
                        if (errors.shippingAddress) {
                          setErrors((prev) => ({ ...prev, shippingAddress: "" }));
                        }
                      }}
                      className={cn(
                        "w-full min-w-0 h-10 px-3 border rounded-lg bg-white text-ink text-sm transition-all placeholder:text-[#909098] focus:border-brand focus:shadow-[0_0_0_3px_rgba(189,32,45,0.12)] focus:outline-none focus-visible:outline-none",
                        errors.shippingAddress ? "border-brand" : "border-[#dedee2]"
                      )}
                    />
                    {errors.shippingAddress && (
                      <span id="shippingAddress-error" className="text-[#a11929] text-xs" role="alert">
                        {errors.shippingAddress}
                      </span>
                    )}
                  </div>
                </div>

                <div className="flex flex-col gap-1.5 min-w-0">
                  <label className="text-[#424245] text-xs font-semibold" htmlFor="note">
                    Ghi chú đơn hàng <span className="text-muted font-normal">(Tùy chọn)</span>
                  </label>
                  <textarea
                    id="note"
                    disabled={isSubmitting}
                    placeholder="Lời dặn riêng: Giao giờ hành chính, gọi trước khi giao..."
                    value={note}
                    onChange={(e) => setNote(e.target.value)}
                    className="w-full min-w-0 px-3 py-2.5 min-h-[76px] resize-y border border-[#dedee2] rounded-lg bg-white text-ink text-sm leading-normal transition-all placeholder:text-[#909098] focus:border-brand focus:shadow-[0_0_0_3px_rgba(189,32,45,0.12)] focus:outline-none focus-visible:outline-none"
                  />
                </div>
              </div>

              <div className="border-t border-[#eeeeef] my-6" />

              <div className="flex items-center gap-2.5 mb-4">
                <span className="inline-flex flex-none w-6 h-6 items-center justify-center rounded-full bg-[#1d1d1f] text-white text-[11px] font-semibold">
                  2
                </span>
                <h2 className="m-0 text-[15px] font-semibold text-ink">
                  Phương thức thanh toán
                </h2>
              </div>

              <div className="grid gap-3">
                <label
                  className={cn(
                    "flex items-start gap-3 p-4 border rounded-xl cursor-pointer transition-colors",
                    paymentMethod === "COD"
                      ? "border-brand bg-[#fff8f8]"
                      : "border-[#e5e5e7] hover:border-[#c4c4c9]"
                  )}
                >
                  <input
                    type="radio"
                    name="paymentMethod"
                    value="COD"
                    disabled={isSubmitting}
                    checked={paymentMethod === "COD"}
                    onChange={() => setPaymentMethod("COD")}
                    className="flex-none w-4 h-4 mt-0.5 accent-brand cursor-pointer"
                  />
                  <div className="min-w-0 flex-1">
                    <div className="text-[13px] font-semibold text-ink">
                      Thanh toán khi nhận hàng (COD)
                    </div>
                    <div className="mt-1 text-muted text-xs leading-relaxed">
                      Kiểm tra hàng và thanh toán tiền mặt trực tiếp cho nhân viên giao hàng.
                    </div>
                  </div>
                </label>

                <label
                  className={cn(
                    "flex items-start gap-3 p-4 border rounded-xl cursor-pointer transition-colors",
                    paymentMethod === "BANKING"
                      ? "border-brand bg-[#fff8f8]"
                      : "border-[#e5e5e7] hover:border-[#c4c4c9]"
                  )}
                >
                  <input
                    type="radio"
                    name="paymentMethod"
                    value="BANKING"
                    disabled={isSubmitting}
                    checked={paymentMethod === "BANKING"}
                    onChange={() => setPaymentMethod("BANKING")}
                    className="flex-none w-4 h-4 mt-0.5 accent-brand cursor-pointer"
                  />
                  <div className="min-w-0 flex-1">
                    <div className="flex flex-wrap items-center gap-2">
                      <span className="text-[13px] font-semibold text-ink">
                        Chuyển khoản liên ngân hàng (VietQR)
                      </span>
                      <span className="px-1.5 py-0.5 rounded bg-[#fff5f5] border border-[#f5c2c7] text-brand text-[10px] font-semibold">
                        Tự động duyệt
                      </span>
                    </div>
                    <div className="mt-1 text-muted text-xs leading-relaxed">
                      Tạo mã QR động đúng số tiền và nội dung đơn, quét nhanh qua ứng dụng ngân hàng.
                    </div>

                    {paymentMethod === "BANKING" && (
                      <div className="grid gap-2.5 mt-3.5 p-3.5 border border-[#e5e5e7] rounded-lg bg-white text-[#53535a] text-xs [overflow-wrap:anywhere]">
                        <div className="flex flex-col gap-1.5">
                          <label className="text-[#424245] text-xs font-semibold" htmlFor="bankSelect">
                            Ngân hàng thụ hưởng
                          </label>
                          <CustomSelect
                            id="bankSelect"
                            disabled={isSubmitting}
                            value={selectedBankBin}
                            onChange={setSelectedBankBin}
                            ariaLabel="Chọn ngân hàng thụ hưởng"
                            options={SUPPORTED_BANKS.map((b) => ({ value: b.bin, label: b.name }))}
                          />
                        </div>
                        <div className="grid grid-cols-1 sm:grid-cols-2 gap-1.5 pt-1 text-xs">
                          <p className="m-0">
                            <span className="text-muted">Số TK:</span>{" "}
                            <strong className="text-ink tabular-nums">{bankAccount}</strong>
                          </p>
                          <p className="m-0">
                            <span className="text-muted">Chủ TK:</span>{" "}
                            <strong className="text-ink">{bankAccountName}</strong>
                          </p>
                        </div>
                        <span className="text-muted text-[11px] leading-relaxed">
                          * Mã QR chính thức sẽ hiển thị ngay sau khi bấm &ldquo;Xác nhận đặt hàng&rdquo;.
                        </span>
                      </div>
                    )}
                  </div>
                </label>
              </div>
            </div>

            {/* Right Column: Order Summary */}
            <aside className="min-w-0 m-0 p-5 border border-[#e5e5e7] rounded-xl bg-white shadow-[0_1px_2px_rgba(0,0,0,0.03)] lg:sticky lg:top-20">
              <div className="flex flex-wrap gap-2 items-center justify-between pb-3.5 mb-3.5 border-b border-[#eeeeef]">
                <div className="flex items-center gap-2">
                  <h2 className="text-[15px] font-semibold text-ink m-0">
                    Tóm tắt đơn hàng
                  </h2>
                  <span className="text-xs text-muted font-medium">
                    ({totalUnitCount} sp)
                  </span>
                </div>
                {isBuyNow ? (
                  <span className="text-brand text-xs font-medium">
                    Mua ngay
                  </span>
                ) : (
                  <Link
                    href="/cart"
                    className="text-brand text-xs font-medium no-underline hover:underline hover:underline-offset-2"
                  >
                    Sửa giỏ hàng
                  </Link>
                )}
              </div>

              <div className="divide-y divide-[#f1f1f4] max-h-[260px] overflow-y-auto pr-1 mb-4">
                {checkoutItems.map((it) => (
                  <div className="grid grid-cols-[48px_minmax(0,1fr)] gap-x-3 gap-y-1 items-start py-3 first:pt-0 last:pb-0" key={it.key}>
                    <div className="row-span-2 w-12 h-12 rounded-lg overflow-hidden relative bg-[#f7f7f9] border border-[#eeeeef]">
                      {it.imageUrl ? (
                        <Image
                          src={it.imageUrl}
                          alt={it.productName}
                          fill
                          sizes="48px"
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
                      <div className="mt-0.5 text-muted text-[11px] leading-snug truncate">
                        {it.variantName}
                      </div>
                    </div>

                    <div className="col-start-2 flex items-center justify-between gap-2 flex-wrap">
                      <span className="text-[13px] font-semibold text-ink tabular-nums">
                        {formatPrice(it.totalPrice)}
                      </span>
                      {isBuyNow && (
                        <div className="inline-flex items-center border border-[#d5d5d5] focus-within:border-[#8c8c94] rounded-md overflow-hidden bg-white transition-colors">
                          <button
                            type="button"
                            disabled={loadingPreview || buyNowQty <= 1}
                            onClick={() =>
                              handleBuyNowQtyChange(buyNowQty - 1, it.stockQuantity)
                            }
                            aria-label="Giảm số lượng"
                            className="w-6 h-6 flex items-center justify-center border-none bg-transparent text-ink text-xs cursor-pointer hover:enabled:bg-[#f5f5f7] disabled:opacity-40 disabled:cursor-not-allowed focus-visible:!outline-none"
                          >
                            -
                          </button>
                          <input
                            type="text"
                            inputMode="numeric"
                            aria-label="Số lượng sản phẩm"
                            disabled={loadingPreview || isSubmitting}
                            value={buyNowQtyInput}
                            onFocus={(e) => e.currentTarget.select()}
                            onChange={(e) =>
                              setBuyNowQtyInput(e.target.value.replace(/\D/g, ""))
                            }
                            onBlur={() => commitBuyNowQty(it.stockQuantity)}
                            onKeyDown={(e) => {
                              if (e.key === "Enter") {
                                e.preventDefault();
                                commitBuyNowQty(it.stockQuantity);
                                e.currentTarget.blur();
                              } else if (e.key === "Escape") {
                                e.preventDefault();
                                setBuyNowQtyInput(String(buyNowQty));
                                e.currentTarget.blur();
                              }
                            }}
                            className="w-10 h-6 px-1 text-center text-xs font-semibold tabular-nums text-ink border-y-0 border-x border-[#e5e5e7] bg-transparent outline-none focus:outline-none focus-visible:!outline-none focus:bg-[#f7f7f9] disabled:opacity-50"
                          />
                          <button
                            type="button"
                            disabled={loadingPreview || buyNowQty >= it.stockQuantity}
                            onClick={() =>
                              handleBuyNowQtyChange(buyNowQty + 1, it.stockQuantity)
                            }
                            aria-label="Tăng số lượng"
                            className="w-6 h-6 flex items-center justify-center border-none bg-transparent text-ink text-xs cursor-pointer hover:enabled:bg-[#f5f5f7] disabled:opacity-40 disabled:cursor-not-allowed focus-visible:!outline-none"
                          >
                            +
                          </button>
                        </div>
                      )}
                    </div>
                  </div>
                ))}
              </div>

              {useServerPreview && previewError && (
                <p className="text-[#dc2626] text-xs mb-3 font-medium" role="alert">
                  {previewError}
                </p>
              )}

              {/* Voucher Wallet + Input */}
              <div className="mb-4 p-3.5 border border-[#e5e5e7] rounded-xl bg-[#fafafa]">
                <div className="flex items-center justify-between mb-2.5">
                  <h3 className="m-0 flex items-center gap-1.5 text-xs font-semibold text-ink">
                    <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" className="text-brand" aria-hidden="true">
                      <path d="M2 9a3 3 0 0 1 0 6v2a2 2 0 0 0 2 2h16a2 2 0 0 0 2-2v-2a3 3 0 0 1 0-6V7a2 2 0 0 0-2-2H4a2 2 0 0 0-2 2Z" />
                      <path d="M13 5v2" />
                      <path d="M13 17v2" />
                      <path d="M13 11v2" />
                    </svg>
                    Mã giảm giá của tôi
                  </h3>
                  {effectiveAppliedVoucher && (
                    <button
                      type="button"
                      onClick={handleRemoveVoucher}
                      className="bg-transparent border-0 text-brand text-xs font-semibold cursor-pointer hover:underline"
                    >
                      Gỡ bỏ
                    </button>
                  )}
                </div>

                {effectiveAppliedVoucher && (
                  <div className="px-2.5 py-2 mb-2.5 bg-[#fff5f5] border border-[#f5c2c7] rounded-lg flex items-center justify-between text-xs">
                    <div className="flex items-center gap-1.5 min-w-0">
                      <span className="bg-brand text-white px-1.5 py-0.5 rounded text-[10px] font-semibold shrink-0">
                        Đang dùng
                      </span>
                      <span className="font-mono font-bold text-brand truncate">
                        {effectiveAppliedVoucher.code}
                      </span>
                    </div>
                    <span className="font-semibold text-brand tabular-nums shrink-0">
                      -{formatPrice(effectiveDiscount)}
                    </span>
                  </div>
                )}

                {voucherError && (
                  <p className="text-[#dc2626] text-xs mb-2.5 font-medium" role="alert">
                    {voucherError}
                  </p>
                )}

                {loadingVouchers ? (
                  <p className="text-muted text-xs my-1.5">Đang tải mã giảm giá…</p>
                ) : myVouchers.length > 0 ? (
                  <div className="flex flex-col gap-2 max-h-[190px] overflow-y-auto mb-2.5 pr-0.5">
                    {myVouchers.map((voucher) => {
                      const isApplied = effectiveAppliedVoucher?.code === voucher.code;
                      const effectiveAmountAfterOrderPromo = Math.max(
                        0,
                        effectiveSubtotal - effectiveOrderPromoDiscount
                      );
                      const isEligible =
                        effectiveAmountAfterOrderPromo >= (voucher.minOrderValue || 0);
                      const remainingForMin = Math.max(
                        0,
                        (voucher.minOrderValue || 0) - effectiveAmountAfterOrderPromo
                      );
                      const isSurveyReward = voucher.assignedType === "SURVEY_REWARD";
                      const isStorePublic = voucher.assignedType === "STORE_PUBLIC";

                      return (
                        <div
                          key={voucher.userVoucherId || voucher.code}
                          className={cn(
                            "flex items-center justify-between p-2.5 bg-white border rounded-lg text-xs transition-colors",
                            isApplied
                              ? "border-brand bg-[#fff8f8]"
                              : !isEligible
                                ? "opacity-60 bg-[#f7f7f9] border-[#e5e5e7]"
                                : "border-[#e5e5e7] hover:border-[#c4c4c9]"
                          )}
                        >
                          <div className="min-w-0 flex-1 pr-2">
                            <div className="flex items-center gap-1.5 mb-0.5 flex-wrap">
                              <span className="font-mono font-bold text-ink px-1.5 py-0.5 bg-[#f3f3f5] rounded text-[11px]">
                                {voucher.code}
                              </span>
                              {isSurveyReward && (
                                <span className="bg-[#fff5f5] text-brand border border-[#f5c2c7] text-[10px] font-semibold px-1.5 py-0.5 rounded">
                                  Thưởng khảo sát
                                </span>
                              )}
                              {isStorePublic && (
                                <span className="bg-[#eff6ff] text-[#1d4ed8] border border-[#bfdbfe] text-[10px] font-semibold px-1.5 py-0.5 rounded">
                                  Ưu đãi cửa hàng
                                </span>
                              )}
                            </div>
                            <div className="font-medium text-ink truncate">{voucher.title}</div>
                            {voucher.minOrderValue > 0 && (
                              <div className="text-[11px] text-muted mt-0.5">
                                {isEligible ? (
                                  <>Đơn tối thiểu: {formatPrice(voucher.minOrderValue)}</>
                                ) : (
                                  <span className="text-brand font-medium">
                                    Mua thêm {formatPrice(remainingForMin)} để dùng mã này
                                  </span>
                                )}
                              </div>
                            )}
                          </div>

                          <div className="shrink-0">
                            {isApplied ? (
                              <button
                                type="button"
                                onClick={handleRemoveVoucher}
                                className="inline-flex items-center gap-1 px-2.5 py-1 rounded-md bg-[#f3f3f5] text-ink font-medium cursor-pointer hover:bg-[#e5e5e7]"
                                disabled={applyingVoucher}
                              >
                                <svg width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.5" aria-hidden="true">
                                  <path d="M20 6 9 17l-5-5" />
                                </svg>
                                Đang dùng
                              </button>
                            ) : (
                              <button
                                type="button"
                                onClick={() => void handleApplyVoucherCode(voucher.code)}
                                className={cn(
                                  "px-2.5 py-1 rounded-md font-semibold transition-colors",
                                  isEligible
                                    ? "bg-brand text-white hover:bg-brand-hover cursor-pointer"
                                    : "bg-[#f1f1f4] text-[#9b9ba3] cursor-not-allowed"
                                )}
                                disabled={!isEligible || applyingVoucher}
                              >
                                {isEligible ? "Áp dụng" : "Chưa đủ ĐK"}
                              </button>
                            )}
                          </div>
                        </div>
                      );
                    })}
                  </div>
                ) : (
                  <div className="text-center py-2.5 px-2 bg-white border border-[#e5e5e7] rounded-lg text-xs mb-2.5">
                    <p className="text-muted m-0">Bạn chưa có mã giảm giá nào trong ví.</p>
                    <Link href="/surveys" className="text-brand font-semibold hover:underline inline-block mt-1 no-underline">
                      Hoàn thành khảo sát để nhận mã
                    </Link>
                  </div>
                )}

                <div className="flex gap-2">
                  <input
                    type="text"
                    placeholder="Nhập mã ưu đãi khác..."
                    value={voucherInput}
                    onChange={(e) => {
                      setVoucherInput(e.target.value.toUpperCase());
                      if (voucherError) setVoucherError("");
                    }}
                    className="flex-1 min-w-0 h-9 px-3 border border-[#dedee2] bg-white rounded-lg text-xs uppercase outline-none focus:border-brand"
                  />
                  <button
                    type="button"
                    onClick={() => void handleApplyVoucherCode(voucherInput)}
                    disabled={!voucherInput.trim() || applyingVoucher}
                    className="h-9 px-3 rounded-lg bg-ink text-white text-xs font-semibold hover:bg-brand disabled:opacity-50 disabled:cursor-not-allowed cursor-pointer transition-colors"
                  >
                    Áp dụng
                  </button>
                </div>
              </div>

              <div className="grid gap-2.5 pb-3.5 mb-3.5 border-b border-[#eeeeef] text-[13px]">
                <div className="flex justify-between items-center text-[#55555b]">
                  <span>Tạm tính ({checkoutItems.length} món)</span>
                  <span className="tabular-nums text-ink font-medium">{formatPrice(effectiveSubtotal)}</span>
                </div>

                {effectiveOrderPromoDiscount > 0 && (
                  <div className="flex justify-between items-center text-brand font-medium">
                    <span>
                      Khuyến mãi hóa đơn{effectiveOrderPromoName ? ` (${effectiveOrderPromoName})` : ""}
                    </span>
                    <span className="tabular-nums">-{formatPrice(effectiveOrderPromoDiscount)}</span>
                  </div>
                )}

                {effectiveDiscount > 0 && (
                  <div className="flex justify-between items-center text-brand font-medium">
                    <span>Voucher ({effectiveAppliedVoucher?.code})</span>
                    <span className="tabular-nums">-{formatPrice(effectiveDiscount)}</span>
                  </div>
                )}

                <div className="flex justify-between items-center text-[#55555b]">
                  <span>Phí vận chuyển</span>
                  <span className="text-muted">
                    {shippingFee === 0 ? "Chưa tính phí" : formatPrice(shippingFee)}
                  </span>
                </div>
              </div>

              <div className="flex justify-between items-baseline mb-4">
                <span className="text-sm font-semibold text-ink">Tổng thanh toán</span>
                <span className="text-[1.25rem] font-bold text-ink tracking-[-0.02em] tabular-nums">
                  {formatPrice(grandTotal)}
                </span>
              </div>

              <button
                type="submit"
                disabled={
                  isSubmitting ||
                  (useServerPreview
                    ? loadingPreview || !!previewError || checkoutItems.length === 0
                    : busy || !!cartError)
                }
                className="flex items-center justify-center gap-2 w-full min-h-[42px] px-4 py-2.5 border-0 rounded-lg bg-brand text-white text-[0.9rem] font-semibold cursor-pointer hover:enabled:bg-brand-hover disabled:cursor-not-allowed disabled:opacity-65 transition-colors"
              >
                {isSubmitting && (
                  <span
                    className="shrink-0 w-4 h-4 border-2 border-white/40 border-t-white rounded-full animate-spin"
                    aria-hidden="true"
                  />
                )}
                {isSubmitting ? "Đang xác nhận đơn…" : "Xác nhận đặt hàng"}
              </button>

              <p
                className={cn(
                  "text-[#63636b] text-[11px] leading-relaxed",
                  isSubmitting && "mt-2.5"
                )}
                role="status"
                aria-live="polite"
              >
                {isSubmitting ? "Đang gửi đơn đến hệ thống. Vui lòng chờ và không đóng trang." : ""}
              </p>

              <p className="mt-3 mb-0 text-muted text-[11px] leading-relaxed text-center">
                Bằng việc đặt hàng, bạn đồng ý với Điều khoản &amp; Chính sách bảo mật của TechStoree.
              </p>
            </aside>
          </div>
        </form>
      </div>
    </main>
  );
}

export default function CheckoutPage() {
  return (
    <Suspense
      fallback={
        <main className="min-h-[calc(100vh-68px)] px-4 py-[26px] pb-[52px] sm:px-6 sm:py-11 sm:pb-20 bg-[#f5f5f7] text-ink leading-[1.55]">
          <div className="max-w-[1200px] mx-auto min-w-0" role="status">
            <p>Đang tải trang thanh toán…</p>
          </div>
        </main>
      }
    >
      <CheckoutContent />
    </Suspense>
  );
}
