import type { Metadata } from "next";
import { Suspense } from "react";
import ReviewsClient from "./reviews-client";

export const metadata: Metadata = {
  title: "Đánh giá của tôi | TechStoree",
  description:
    "Chia sẻ cảm nhận về các sản phẩm bạn đã mua và theo dõi phản hồi từ TechStoree.",
};

export default function ReviewsPage() {
  return (
    <Suspense
      fallback={
        <p role="status" style={{ padding: "48px 24px", textAlign: "center" }}>
          Đang tải đánh giá của bạn…
        </p>
      }
    >
      <ReviewsClient />
    </Suspense>
  );
}
