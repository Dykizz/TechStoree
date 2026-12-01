"use client";

import Link from "next/link";
import { useRouter, useSearchParams } from "next/navigation";
import { useEffect, useState } from "react";
import ReviewCard, { reviewDate } from "../../components/reviews/ReviewCard";
import ReviewComposer from "../../components/reviews/ReviewComposer";
import ReviewThumbnail from "../../components/reviews/ReviewThumbnail";
import Pagination from "../../components/ui/Pagination";
import {
  canEditReview,
  reviewRequest,
  type MyReview,
  type PendingReviewItem,
  type ReviewPage,
} from "../../lib/reviews";
import { useProtectedSession } from "../../lib/use-protected-session";
import {
  AlertCircleIcon,
  ArrowLeftIcon,
  ArrowUpRightIcon,
  CalendarIcon,
  CheckCircleIcon,
  EditIcon,
  ShoppingBagIcon,
  StarIcon,
} from "./review-icons";
import styles from "./reviews.module.css";

type Lists = {
  pending: ReviewPage<PendingReviewItem>;
  reviewed: ReviewPage<MyReview>;
};

export default function ReviewsClient() {
  const session = useProtectedSession();
  const router = useRouter();
  const query = useSearchParams();
  const tab = query.get("tab") === "reviewed" ? "reviewed" : "pending";
  const rawPage = Number(query.get("page") || 1);
  const page = Number.isSafeInteger(rawPage) && rawPage > 0 ? rawPage : 1;
  const target = Number(query.get("orderItem") || 0);
  const userId = session.user?.userId;
  const [result, setResult] = useState<{ key: string; lists: Lists } | null>(null);
  const [error, setError] = useState("");
  const [attempt, setAttempt] = useState(0);
  const [notice, setNotice] = useState("");
  const [composer, setComposer] = useState<{
    item?: PendingReviewItem;
    review?: MyReview;
  } | null>(null);
  const key = `${userId}:${tab}:${page}:${target}:${attempt}`;

  useEffect(() => {
    if (!userId) return;
    const controller = new AbortController();
    async function load() {
      try {
        // A deep link from an order locates its actual item across pagination.
        const firstPage = target ? 1 : page;
        const size = target ? 100 : 6;
        const [pending, reviewed] = await Promise.all([
          reviewRequest<ReviewPage<PendingReviewItem>>(
            `/api/reviews/pending?page=${tab === "pending" ? firstPage : 1}&pageSize=${tab === "pending" ? size : 1}`,
            { signal: controller.signal },
          ),
          reviewRequest<ReviewPage<MyReview>>(
            `/api/reviews/my-reviews?page=${tab === "reviewed" ? firstPage : 1}&pageSize=${tab === "reviewed" ? size : 1}`,
            { signal: controller.signal },
          ),
        ]);
        const lists = { pending, reviewed };
        if (target) {
          const selected = lists[tab];
          let items: (PendingReviewItem | MyReview)[] = selected.items;
          for (
            let nextPage = 2;
            nextPage <= selected.meta.totalPages &&
            !items.some((item) => item.orderItemId === target);
            nextPage++
          ) {
            const next = await reviewRequest<
              ReviewPage<PendingReviewItem | MyReview>
            >(
              `/api/reviews/${tab === "pending" ? "pending" : "my-reviews"}?page=${nextPage}&pageSize=100`,
              { signal: controller.signal },
            );
            items = next.items;
          }
          const matched = items.find((item) => item.orderItemId === target);
          if (tab === "pending") {
            lists.pending = {
              items: matched ? [matched as PendingReviewItem] : [],
              meta: {
                page: 1,
                pageSize: 1,
                totalPages: 1,
                totalItems: matched ? 1 : 0,
              },
            };
          } else {
            lists.reviewed = {
              items: matched ? [matched as MyReview] : [],
              meta: {
                page: 1,
                pageSize: 1,
                totalPages: 1,
                totalItems: matched ? 1 : 0,
              },
            };
          }
        }
        if (!controller.signal.aborted) {
          setResult({ key, lists });
          setError("");
        }
      } catch (e) {
        if (!controller.signal.aborted) {
          setError(
            e instanceof Error
              ? e.message
              : "Không thể tải đánh giá của bạn.",
          );
        }
      }
    }
    void load();
    return () => controller.abort();
  }, [userId, tab, page, target, attempt, key]);

  function navigate(nextTab: string, nextPage = 1) {
    setError("");
    router.replace(`/reviews?tab=${nextTab}&page=${nextPage}`, {
      scroll: false,
    });
  }

  function saved(review: MyReview) {
    setComposer(null);
    setNotice(
      `Đã ${composer?.review ? "cập nhật" : "gửi"} đánh giá cho ${review.productName}.`,
    );
    setError("");
    setAttempt((value) => value + 1);
    router.replace(`/reviews?tab=reviewed&orderItem=${review.orderItemId}`, {
      scroll: false,
    });
  }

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
                className={styles.primaryActionBtn}
                onClick={session.retry}
              >
                Thử lại
              </button>
            </div>
          ) : (
            <div
              className={styles.skeletonStack}
              aria-busy="true"
              aria-label="Đang kiểm tra phiên đăng nhập"
            >
              <div className={styles.skeletonHeader} />
              <div className={styles.skeletonCard} />
              <div className={styles.skeletonCard} />
            </div>
          )}
        </div>
      </main>
    );
  }

  const loading = result?.key !== key;
  const list = result?.lists[tab];
  const pendingCount = result?.lists.pending.meta.totalItems ?? 0;
  const reviewedCount = result?.lists.reviewed.meta.totalItems ?? 0;

  return (
    <main className={styles.main}>
      <div className={styles.container}>
        <Link href="/profile" className={styles.backLink}>
          <ArrowLeftIcon className={styles.inlineIcon} />
          <span>Quay lại Hồ sơ cá nhân</span>
        </Link>

        <header className={styles.pageHeader}>
          <div>
            <h1 className={styles.title}>Đánh giá của tôi</h1>
            <p className={styles.description}>
              Nhận xét sản phẩm bạn đã mua và phản hồi từ cửa hàng.
            </p>
          </div>

          <Link href="/orders" className={styles.headerActionLink}>
            <ShoppingBagIcon className={styles.inlineIcon} />
            <span>Xem đơn hàng</span>
            <ArrowUpRightIcon className={styles.inlineIcon} />
          </Link>
        </header>

        {/* TAB GẠCH CHÂN TỐI GIẢN */}
        <div className={styles.tabSection}>
          <div
            className={styles.tabBar}
            role="group"
            aria-label="Danh sách đánh giá"
          >
            <button
              type="button"
              aria-pressed={tab === "pending"}
              className={`${styles.tabBtn} ${
                tab === "pending" ? styles.tabBtnActive : ""
              }`}
              onClick={() => navigate("pending")}
            >
              <span>Chờ đánh giá</span>
              {!loading && (
                <span className={styles.tabCount}>{pendingCount}</span>
              )}
            </button>
            <button
              type="button"
              aria-pressed={tab === "reviewed"}
              className={`${styles.tabBtn} ${
                tab === "reviewed" ? styles.tabBtnActive : ""
              }`}
              onClick={() => navigate("reviewed")}
            >
              <span>Đã đánh giá</span>
              {!loading && (
                <span className={styles.tabCount}>{reviewedCount}</span>
              )}
            </button>
          </div>

          <p className={styles.tabHint}>
            {tab === "pending"
              ? "Bạn có thể đánh giá từng sản phẩm sau khi đơn hàng đã được giao thành công."
              : "Bạn có thể chỉnh sửa đánh giá trong vòng 30 ngày kể từ lần gửi đầu tiên."}
          </p>
        </div>

        <div className={styles.feed}>
          {notice && (
            <div className={styles.noticeCard} role="status">
              <CheckCircleIcon className={styles.btnIcon} />
              <span>{notice}</span>
            </div>
          )}

          {!!target && (
            <div className={styles.targetBanner}>
              <span>Đang xem sản phẩm từ đơn hàng bạn đã chọn.</span>
              <button
                type="button"
                className={styles.targetResetBtn}
                onClick={() => navigate(tab)}
              >
                Xem tất cả
              </button>
            </div>
          )}

          {error ? (
            <div className={styles.alertCard} role="alert">
              <div className={styles.alertLeft}>
                <AlertCircleIcon className={styles.btnIcon} />
                <span>{error}</span>
              </div>
              <button
                type="button"
                className={styles.alertRetryBtn}
                onClick={() => {
                  setError("");
                  setAttempt((value) => value + 1);
                }}
              >
                Thử lại
              </button>
            </div>
          ) : loading ? (
            <div
              className={styles.cardList}
              aria-busy="true"
              aria-label="Đang tải đánh giá"
            >
              <div className={styles.skeletonCard} />
              <div className={styles.skeletonCard} />
            </div>
          ) : !list?.items.length ? (
            <div className={styles.stateCard}>
              <div className={styles.stateIconWrap}>
                <StarIcon className={styles.stateIcon} />
              </div>
              <h2 className={styles.stateTitle}>
                {target
                  ? "Sản phẩm không còn trong danh sách này"
                  : tab === "pending"
                    ? "Chưa có sản phẩm chờ đánh giá"
                    : "Chưa có đánh giá nào"}
              </h2>
              <p className={styles.stateText}>
                {target
                  ? "Sản phẩm có thể đã được đánh giá hoặc chưa đủ điều kiện. Bạn có thể xem lại cả hai danh sách."
                  : tab === "pending"
                    ? "Các sản phẩm đã giao thành công nhưng chưa được đánh giá sẽ xuất hiện tại đây."
                    : "Sau khi nhận hàng, bạn có thể chia sẻ trải nghiệm từ mục Chờ đánh giá."}
              </p>
              <Link className={styles.primaryActionBtn} href="/orders">
                <span>Xem đơn hàng</span>
                <ArrowUpRightIcon className={styles.btnIcon} />
              </Link>
            </div>
          ) : tab === "pending" ? (
            <div className={styles.cardList}>
              {result!.lists.pending.items.map((item) => (
                <article className={styles.pendingCard} key={item.orderItemId}>
                  <div className={styles.pendingTop}>
                    <Link
                      href={`/orders?code=${encodeURIComponent(item.orderCode)}`}
                      className={styles.orderCodeLink}
                    >
                      Đơn {item.orderCode}
                    </Link>
                    <span className={styles.orderDate}>
                      <CalendarIcon className={styles.inlineIcon} />
                      <time dateTime={item.orderDate}>
                        {reviewDate(item.orderDate)}
                      </time>
                    </span>
                  </div>

                  <div className={styles.pendingBody}>
                    <ReviewThumbnail
                      src={item.imageUrl}
                      name={item.productName}
                    />
                    <div className={styles.pendingInfo}>
                      <Link
                        className={styles.productTitleLink}
                        href={`/products/${item.productId}`}
                      >
                        {item.productName}
                      </Link>
                      <div className={styles.pendingMetaRow}>
                        {item.variantName && (
                          <span className={styles.variantPill}>
                            {item.variantName}
                          </span>
                        )}
                        <span className={styles.qtyText}>
                          Số lượng: {item.quantity}
                        </span>
                      </div>
                    </div>
                    <button
                      type="button"
                      className={styles.writeBtn}
                      onClick={() => setComposer({ item })}
                    >
                      <EditIcon className={styles.btnIcon} />
                      <span>Viết đánh giá</span>
                    </button>
                  </div>
                </article>
              ))}
            </div>
          ) : (
            <div className={styles.reviewedList}>
              {result!.lists.reviewed.items.map((review) => (
                <ReviewCard
                  key={review.reviewId}
                  review={review}
                  own
                  hidden={review.isHidden}
                  actions={
                    <>
                      <Link
                        className={styles.actionOrderLink}
                        href={`/orders?code=${encodeURIComponent(review.orderCode)}`}
                      >
                        <span>Đơn {review.orderCode}</span>
                        <ArrowUpRightIcon className={styles.inlineIcon} />
                      </Link>
                      {canEditReview(review) ? (
                        <button
                          type="button"
                          className={styles.editBtn}
                          onClick={() => setComposer({ review })}
                        >
                          <EditIcon className={styles.btnIcon} />
                          <span>Chỉnh sửa</span>
                        </button>
                      ) : (
                        <span className={styles.expiredEditNote}>
                          Đã hết thời hạn chỉnh sửa 30 ngày
                        </span>
                      )}
                    </>
                  }
                />
              ))}
            </div>
          )}

          {!error && !loading && list && !target && list.meta.totalPages > 1 && (
            <Pagination
              currentPage={page}
              totalPages={list.meta.totalPages}
              onPageChange={(nextPage) => navigate(tab, nextPage)}
              className="mt-2"
            />
          )}
        </div>

        {composer && (
          <ReviewComposer
            item={composer.item}
            review={composer.review}
            onClose={() => setComposer(null)}
            onSaved={saved}
          />
        )}
      </div>
    </main>
  );
}
