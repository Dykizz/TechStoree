"use client";

import { useEffect, useState } from "react";

interface CancelOrderModalProps {
  open: boolean;
  orderCode: string;
  isSubmitting?: boolean;
  onClose: () => void;
  onConfirm: (reason: string) => void;
}

export default function CancelOrderModal({
  open,
  orderCode,
  isSubmitting = false,
  onClose,
  onConfirm,
}: CancelOrderModalProps) {
  const [reason, setReason] = useState("");

  useEffect(() => {
    if (!open) {
      setReason("");
      return;
    }

    const handleKeyDown = (event: KeyboardEvent) => {
      if (event.key === "Escape" && !isSubmitting) {
        onClose();
      }
    };

    document.addEventListener("keydown", handleKeyDown);
    return () => document.removeEventListener("keydown", handleKeyDown);
  }, [open, isSubmitting, onClose]);

  if (!open) return null;

  return (
    <div
      className="fixed inset-0 z-50 flex items-center justify-center bg-black/45 p-4 backdrop-blur-[2px]"
      onClick={() => {
        if (!isSubmitting) onClose();
      }}
    >
      <div
        role="dialog"
        aria-modal="true"
        aria-labelledby="cancel-order-modal-title"
        className="w-full max-w-[560px] rounded-2xl border border-[#e5e7eb] bg-white p-6 shadow-2xl"
        onClick={(event) => event.stopPropagation()}
      >
        <div className="mb-4 flex items-start gap-3">
          <div className="flex h-10 w-10 shrink-0 items-center justify-center rounded-xl bg-[#fff1f2] text-[#e11d48]">
            <svg
              className="h-5 w-5"
              fill="none"
              viewBox="0 0 24 24"
              stroke="currentColor"
              strokeWidth="2"
              aria-hidden="true"
            >
              <path
                strokeLinecap="round"
                strokeLinejoin="round"
                d="M12 9v4m0 4h.01M10.29 3.86 1.82 18a2 2 0 0 0 1.71 3h16.94a2 2 0 0 0 1.71-3L13.71 3.86a2 2 0 0 0-3.42 0Z"
              />
            </svg>
          </div>
          <div className="min-w-0">
            <h2
              id="cancel-order-modal-title"
              className="m-0 text-lg font-bold text-[#111827]"
            >
              Xác nhận hủy đơn hàng
            </h2>
            <p className="mt-1.5 mb-0 text-sm leading-relaxed text-[#4b5563]">
              Bạn có chắc chắn muốn hủy đơn hàng{" "}
              <span className="font-semibold text-[#111827]">{orderCode}</span>{" "}
              không? Tồn kho và voucher (nếu có) sẽ được hoàn lại.
            </p>
          </div>
        </div>

        <div className="mt-4">
          <label
            htmlFor="cancel-order-reason"
            className="mb-1.5 block text-sm font-medium text-[#374151]"
          >
            Lý do hủy đơn{" "}
            <span className="font-normal text-[#9ca3af]">(không bắt buộc)</span>
          </label>
          <textarea
            id="cancel-order-reason"
            value={reason}
            onChange={(event) => setReason(event.target.value)}
            maxLength={500}
            rows={3}
            disabled={isSubmitting}
            placeholder="Nhập lý do hủy đơn hàng nếu bạn muốn chia sẻ..."
            className="w-full resize-none rounded-xl border border-[#d1d5db] px-3 py-2.5 text-sm text-[#111827] placeholder:text-[#9ca3af] outline-none focus-visible:!outline-none transition-colors focus:border-[#111827] focus:ring-2 focus:ring-[#111827]/10 disabled:bg-[#f9fafb] disabled:opacity-70"
          />
          <div className="mt-1 text-right text-xs text-[#9ca3af]">
            {reason.length}/500
          </div>
        </div>

        <div className="mt-5 flex flex-wrap justify-end gap-2.5">
          <button
            type="button"
            disabled={isSubmitting}
            onClick={onClose}
            className="cursor-pointer rounded-xl border border-[#d1d5db] bg-white px-4 py-2.5 text-sm font-semibold text-[#374151] transition-colors hover:bg-[#f3f4f6] disabled:cursor-not-allowed disabled:opacity-60"
          >
            Giữ lại đơn
          </button>
          <button
            type="button"
            disabled={isSubmitting}
            onClick={() => onConfirm(reason.trim())}
            className="cursor-pointer rounded-xl border-0 bg-[#e11d48] px-4 py-2.5 text-sm font-semibold text-white transition-colors hover:bg-[#be123c] disabled:cursor-not-allowed disabled:opacity-60"
          >
            {isSubmitting ? "Đang hủy..." : "Xác nhận hủy đơn"}
          </button>
        </div>
      </div>
    </div>
  );
}
