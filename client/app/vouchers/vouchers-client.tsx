"use client";

import Link from "next/link";
import { useEffect, useMemo, useState } from "react";
import { useProtectedSession } from "../../lib/use-protected-session";
import { formatPrice } from "../../lib/products-client";
import {
  AlertCircleIcon,
  ArrowLeftIcon,
  ArrowRightIcon,
  ArrowUpRightIcon,
  CalendarIcon,
  CheckIcon,
  CloseIcon,
  CopyIcon,
  GiftIcon,
  SearchIcon,
  ShoppingBagIcon,
  TagIcon,
  TicketIcon,
} from "./voucher-icons";
import styles from "./vouchers.module.css";

export interface UserVoucherItem {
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
  assignedType?: "CLAIMED" | "SURVEY_REWARD" | "ADMIN_GIFT" | string;
  assignedAt?: string;
  isUsed: boolean;
  usedAt?: string | null;
  orderId?: number | null;
  isUsable: boolean;
}

function formatDate(iso: string) {
  if (!iso) return "";
  try {
    const d = new Date(iso);
    if (Number.isNaN(d.getTime())) return iso;
    return d.toLocaleDateString("vi-VN", {
      day: "2-digit",
      month: "2-digit",
      year: "numeric",
    });
  } catch {
    return iso;
  }
}

function getSourceLabel(assignedType?: string) {
  if (assignedType === "SURVEY_REWARD") return "Thưởng khảo sát";
  if (assignedType === "ADMIN_GIFT") return "Quà tặng hệ thống";
  return null;
}

export default function VouchersClient() {
  const session = useProtectedSession();
  const [vouchers, setVouchers] = useState<UserVoucherItem[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState("");
  const [searchQuery, setSearchQuery] = useState("");
  const [copiedCode, setCopiedCode] = useState<string | null>(null);
  const [reloadSeed, setReloadSeed] = useState(0);

  useEffect(() => {
    if (session.status !== "ready") return;

    let active = true;
    async function loadVouchers() {
      setLoading(true);
      setError("");
      try {
        const res = await fetch("/api/vouchers/my-wallet", {
          cache: "no-store",
        });
        const result = await res.json();
        if (!active) return;
        if (!res.ok || !result.success) {
          throw new Error(result.message || "Không thể tải danh sách voucher.");
        }
        setVouchers(Array.isArray(result.data) ? result.data : []);
      } catch (err: unknown) {
        if (active) {
          setError(
            err instanceof Error
              ? err.message
              : "Có lỗi xảy ra khi kết nối máy chủ.",
          );
        }
      } finally {
        if (active) setLoading(false);
      }
    }

    void loadVouchers();

    return () => {
      active = false;
    };
  }, [session.status, reloadSeed]);

  const handleCopy = async (code: string) => {
    try {
      await navigator.clipboard.writeText(code);
    } catch {
      // Clipboard API may be unavailable in restricted contexts.
    }
    setCopiedCode(code);
    window.setTimeout(() => {
      setCopiedCode((prev) => (prev === code ? null : prev));
    }, 2000);
  };

  const usableVouchers = useMemo(
    () => vouchers.filter((v) => v.isUsable),
    [vouchers],
  );

  const filteredVouchers = useMemo(() => {
    const keyword = searchQuery.trim().toLowerCase();
    if (!keyword) return usableVouchers;

    return usableVouchers.filter(
      (v) =>
        v.code.toLowerCase().includes(keyword) ||
        v.title.toLowerCase().includes(keyword) ||
        (v.description ?? "").toLowerCase().includes(keyword),
    );
  }, [usableVouchers, searchQuery]);

  if (session.status !== "ready") {
    return (
      <main className={styles.main}>
        <div className={styles.container}>
          {session.status === "error" ? (
            <div className={styles.stateCard} role="alert">
              <div className={`${styles.stateIconWrap} ${styles.stateIconError}`}>
                <AlertCircleIcon className={styles.stateIcon} />
              </div>
              <h1 className={styles.stateTitle}>Không thể xác thực phiên</h1>
              <p className={styles.stateText}>{session.message}</p>
              <button
                type="button"
                onClick={session.retry}
                className={styles.primaryActionBtn}
              >
                Thử lại
              </button>
            </div>
          ) : (
            <div className={styles.skeletonStack} aria-busy="true" aria-label="Đang tải ví voucher">
              <div className={styles.skeletonHeader} />
              <div className={styles.skeletonTicket} />
              <div className={styles.skeletonTicket} />
            </div>
          )}
        </div>
      </main>
    );
  }

  const hasSearchQuery = searchQuery.trim().length > 0;

  return (
    <main className={styles.main}>
      <div className={styles.container}>
        <Link href="/profile" className={styles.backLink}>
          <ArrowLeftIcon className={styles.inlineIcon} />
          <span>Quay lại Hồ sơ cá nhân</span>
        </Link>

        <header className={styles.pageHeader}>
          <div>
            <h1 className={styles.title}>Mã giảm giá của tôi</h1>
            <p className={styles.description}>
              {loading
                ? "Đang kiểm tra các mã ưu đãi khả dụng…"
                : usableVouchers.length > 0
                  ? `Bạn đang có ${usableVouchers.length} mã ưu đãi có thể áp dụng ngay khi thanh toán.`
                  : "Các mã ưu đãi khả dụng trong tài khoản sẽ xuất hiện tại đây."}
            </p>
          </div>

          <Link href="/surveys" className={styles.headerActionLink}>
            <GiftIcon className={styles.inlineIcon} />
            <span>Làm khảo sát nhận thêm mã</span>
            <ArrowUpRightIcon className={styles.inlineIcon} />
          </Link>
        </header>

        {!loading && !error && usableVouchers.length >= 2 && (
          <div className={styles.searchBarRow}>
            <div className={styles.searchWrap}>
              <SearchIcon className={styles.searchIcon} />
              <input
                type="search"
                value={searchQuery}
                onChange={(e) => setSearchQuery(e.target.value)}
                placeholder="Tìm theo mã hoặc tên ưu đãi..."
                aria-label="Tìm theo mã hoặc tên ưu đãi"
                className={styles.searchInput}
              />
              {searchQuery && (
                <button
                  type="button"
                  onClick={() => setSearchQuery("")}
                  className={styles.searchClearBtn}
                  aria-label="Xóa từ khóa tìm kiếm"
                >
                  <CloseIcon className={styles.inlineIcon} />
                </button>
              )}
            </div>
          </div>
        )}

        <div className={styles.srOnly} aria-live="polite">
          {copiedCode ? `Đã sao chép mã ${copiedCode} vào bộ nhớ tạm.` : ""}
        </div>

        {error ? (
          <div className={styles.stateCard} role="alert">
            <div className={`${styles.stateIconWrap} ${styles.stateIconError}`}>
              <AlertCircleIcon className={styles.stateIcon} />
            </div>
            <h2 className={styles.stateTitle}>Không thể tải mã giảm giá</h2>
            <p className={styles.stateText}>{error}</p>
            <button
              type="button"
              onClick={() => setReloadSeed((prev) => prev + 1)}
              className={styles.primaryActionBtn}
            >
              Tải lại danh sách
            </button>
          </div>
        ) : loading ? (
          <div className={styles.ticketList} aria-busy="true" aria-label="Đang tải danh sách mã giảm giá">
            <div className={styles.skeletonTicket} />
            <div className={styles.skeletonTicket} />
          </div>
        ) : filteredVouchers.length > 0 ? (
          <div className={styles.ticketList}>
            {filteredVouchers.map((v) => {
              const sourceLabel = getSourceLabel(v.assignedType);
              const isCopied = copiedCode === v.code;

              return (
                <article
                  key={v.userVoucherId || v.code}
                  className={styles.ticketCard}
                >
                  {/* PHẦN CUỐNG TRÁI: GIÁ TRỊ GIẢM */}
                  <div className={styles.ticketStub}>
                    <span className={styles.stubEyebrow}>
                      {v.discountType === "PERCENTAGE" ? "GIẢM THEO %" : "GIẢM TRỰC TIẾP"}
                    </span>
                    <div className={styles.stubAmount}>
                      {v.discountType === "PERCENTAGE"
                        ? `${v.discountValue}%`
                        : formatPrice(v.discountValue)}
                    </div>
                    {v.discountType === "PERCENTAGE" &&
                    v.maxDiscountAmount &&
                    v.maxDiscountAmount > 0 ? (
                      <span className={styles.stubSub}>
                        Tối đa {formatPrice(v.maxDiscountAmount)}
                      </span>
                    ) : (
                      <span className={styles.stubSub}>
                        {v.minOrderValue > 0
                          ? `Đơn từ ${formatPrice(v.minOrderValue)}`
                          : "Mọi đơn hàng"}
                      </span>
                    )}
                  </div>

                  {/* ĐƯỜNG RĂNG CƯA GIỮA CUỐNG VÀ THÂN VÉ */}
                  <div className={styles.ticketPerforation} aria-hidden="true">
                    <span className={`${styles.notch} ${styles.notchTop}`} />
                    <span className={styles.perforationLine} />
                    <span className={`${styles.notch} ${styles.notchBottom}`} />
                  </div>

                  {/* PHẦN THÂN PHẢI: CHI TIẾT & HÀNH ĐỘNG */}
                  <div className={styles.ticketMain}>
                    <div className={styles.ticketHeader}>
                      <div className={styles.ticketBadges}>
                        <span className={styles.codeBadge}>{v.code}</span>
                        {sourceLabel && (
                          <span
                            className={`${styles.sourceBadge} ${
                              v.assignedType === "SURVEY_REWARD"
                                ? styles.sourceBadgeSurvey
                                : styles.sourceBadgeGift
                            }`}
                          >
                            {v.assignedType === "SURVEY_REWARD" ? (
                              <GiftIcon className={styles.badgeIcon} />
                            ) : (
                              <TagIcon className={styles.badgeIcon} />
                            )}
                            <span>{sourceLabel}</span>
                          </span>
                        )}
                      </div>
                    </div>

                    <h2 className={styles.ticketTitle}>{v.title}</h2>
                    {v.description && (
                      <p className={styles.ticketDesc}>{v.description}</p>
                    )}

                    <div className={styles.ticketFooter}>
                      <div className={styles.metaGroup}>
                        <span className={styles.metaItem}>
                          <ShoppingBagIcon className={styles.metaIcon} />
                          <span>
                            Tối thiểu{" "}
                            <strong>
                              {v.minOrderValue > 0
                                ? formatPrice(v.minOrderValue)
                                : "0 đ"}
                            </strong>
                          </span>
                        </span>

                        <span className={styles.metaItem}>
                          <CalendarIcon className={styles.metaIcon} />
                          <span>
                            HSD <strong>{formatDate(v.endDate)}</strong>
                          </span>
                        </span>
                      </div>

                      <div className={styles.actionGroup}>
                        <button
                          type="button"
                          onClick={() => void handleCopy(v.code)}
                          className={`${styles.copyBtn} ${isCopied ? styles.copyBtnCopied : ""}`}
                          aria-label={`Sao chép mã ${v.code}`}
                        >
                          {isCopied ? (
                            <>
                              <CheckIcon className={styles.btnIcon} />
                              <span>Đã chép</span>
                            </>
                          ) : (
                            <>
                              <CopyIcon className={styles.btnIcon} />
                              <span>Sao chép</span>
                            </>
                          )}
                        </button>

                        <Link href="/products" className={styles.useBtn}>
                          <span>Dùng ngay</span>
                          <ArrowRightIcon className={styles.btnIcon} />
                        </Link>
                      </div>
                    </div>
                  </div>
                </article>
              );
            })}
          </div>
        ) : (
          <div className={styles.stateCard}>
            <div className={styles.stateIconWrap}>
              <TicketIcon className={styles.stateIcon} />
            </div>
            <h2 className={styles.stateTitle}>
              {usableVouchers.length === 0
                ? "Bạn chưa có mã giảm giá nào khả dụng"
                : "Không tìm thấy mã giảm giá phù hợp"}
            </h2>
            <p className={styles.stateText}>
              {usableVouchers.length === 0
                ? "Tham gia khảo sát sản phẩm tại TechStoree để nhận mã giảm giá vào ví của bạn."
                : "Thử thay đổi hoặc xóa từ khóa tìm kiếm để xem tất cả mã đang có."}
            </p>

            {hasSearchQuery && usableVouchers.length > 0 ? (
              <button
                type="button"
                onClick={() => setSearchQuery("")}
                className={styles.secondaryActionBtn}
              >
                Xem tất cả mã ({usableVouchers.length})
              </button>
            ) : (
              <Link href="/surveys" className={styles.primaryActionBtn}>
                <span>Làm khảo sát nhận voucher</span>
                <ArrowUpRightIcon className={styles.btnIcon} />
              </Link>
            )}
          </div>
        )}
      </div>
    </main>
  );
}
