"use client";

import Link from "next/link";
import { useRouter } from "next/navigation";
import { useEffect, useMemo, useState, type FormEvent } from "react";
import { useProtectedSession } from "@/lib/use-protected-session";
import { publishNotification } from "@/lib/customer-notifications";
import { useSurveys } from "@/hooks/queries/useSurveys";
import { useSurveyDetail } from "@/hooks/queries/useSurveyDetail";
import { useSubmitSurvey } from "@/hooks/mutations/useSubmitSurvey";
import type { SurveyResult } from "@/lib/surveys-api";
import {
  AlertCircleIcon,
  ArrowLeftIcon,
  ArrowRightIcon,
  ArrowUpRightIcon,
  CalendarIcon,
  CheckCircleIcon,
  CheckIcon,
  ClipboardListIcon,
  ClockIcon,
  CloseIcon,
  CopyIcon,
  GiftIcon,
  SearchIcon,
  TicketIcon,
} from "./survey-icons";

type SurveyFilter = "all" | "pending" | "completed";

const FILTER_OPTIONS: ReadonlyArray<{ key: SurveyFilter; label: string }> = [
  { key: "all", label: "Tất cả" },
  { key: "pending", label: "Chưa thực hiện" },
  { key: "completed", label: "Đã hoàn thành" },
];

function formatDate(iso?: string | null) {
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

function formatDateTime(iso?: string | null) {
  if (!iso) return "";
  try {
    const d = new Date(iso);
    if (Number.isNaN(d.getTime())) return iso;
    return `${d.toLocaleDateString("vi-VN")} ${d.toLocaleTimeString("vi-VN", {
      hour: "2-digit",
      minute: "2-digit",
    })}`;
  } catch {
    return iso;
  }
}

export default function SurveysClient({ surveyId }: { surveyId?: string }) {
  const session = useProtectedSession();
  const router = useRouter();

  const isSessionReady = session.status === "ready";
  const {
    data: list = [],
    isLoading: isListLoading,
    error: listQueryError,
    refetch: refetchList,
  } = useSurveys(isSessionReady && !surveyId);

  const {
    data: form,
    isLoading: isDetailLoading,
    error: detailQueryError,
    refetch: refetchDetail,
  } = useSurveyDetail(surveyId, isSessionReady);

  const { mutate: submitSurvey, isPending: submitting } = useSubmitSurvey();

  const [answers, setAnswers] = useState<Record<number, string>>({});
  const [multiAnswers, setMultiAnswers] = useState<Record<number, number[]>>({});
  const [filter, setFilter] = useState<SurveyFilter>("all");
  const [searchQuery, setSearchQuery] = useState("");
  const [actionError, setActionError] = useState("");
  const [result, setResult] = useState<SurveyResult | null>(null);
  const [copiedRewardCode, setCopiedRewardCode] = useState(false);

  function toggleMultiChoice(questionId: number, optionId: number) {
    setMultiAnswers((prev) => {
      const current = prev[questionId] || [];
      const exists = current.includes(optionId);
      const updated = exists
        ? current.filter((id) => id !== optionId)
        : [...current, optionId];
      return { ...prev, [questionId]: updated };
    });
  }

  const queryError = surveyId ? detailQueryError : listQueryError;
  const loaded = surveyId ? Boolean(form) : Boolean(list);
  const loading = surveyId ? isDetailLoading : isListLoading;

  useEffect(() => {
    if (queryError instanceof Error && queryError.message === "UNAUTHORIZED") {
      router.replace(
        `/login?next=${encodeURIComponent(surveyId ? "/surveys/" + surveyId : "/surveys")}`,
      );
    }
  }, [queryError, surveyId, router]);

  // Gửi thông báo đẩy cho các khảo sát mới được giao
  useEffect(() => {
    if (session.status === "ready" && Array.isArray(list) && !surveyId) {
      list.forEach((item) => {
        if (!item.isCompleted && !item.isNotified && !item.isExpired) {
          const published = publishNotification(session.user.userId, {
            id: `survey-assign:${item.surveyId}`,
            kind: "survey",
            title: `Khảo sát mới: ${item.title}`,
            message: item.rewardVoucherTitle
              ? `Làm khảo sát ngay để nhận phần thưởng: ${item.rewardVoucherTitle}!`
              : "Bạn có một bài khảo sát mới cần thực hiện.",
            href: `/surveys/${item.surveyId}`,
          });
          if (published) {
            fetch(`/api/surveys/${item.surveyId}/mark-notified`, {
              method: "POST",
            }).catch(() => {});
          }
        }
      });
    }
  }, [session, list, surveyId]);

  const error =
    actionError ||
    (queryError ? (queryError as Error).message || "Không thể tải khảo sát." : "");

  const sortedQuestions = useMemo(() => {
    if (!form) return [];
    return [...form.questions].sort((a, b) => a.orderNum - b.orderNum);
  }, [form]);

  const answeredCount = useMemo(() => {
    return sortedQuestions.filter((q) => {
      if (q.questionType === "MULTI_CHOICE") {
        return (multiAnswers[q.questionId]?.length ?? 0) > 0;
      }
      return Boolean(answers[q.questionId]?.trim());
    }).length;
  }, [sortedQuestions, answers, multiAnswers]);

  function submit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    if (!form || submitting || result) return;
    const missing = sortedQuestions.find((q) => {
      if (!q.isRequired) return false;
      if (q.questionType === "SINGLE_CHOICE") {
        return !answers[q.questionId]?.trim();
      }
      if (q.questionType === "MULTI_CHOICE") {
        return !multiAnswers[q.questionId] || multiAnswers[q.questionId].length === 0;
      }
      return !answers[q.questionId]?.trim();
    });
    if (missing) {
      setActionError(
        missing.questionType === "MULTI_CHOICE"
          ? `Vui lòng chọn ít nhất 1 đáp án cho: ${missing.questionText}`
          : `Vui lòng trả lời: ${missing.questionText}`,
      );
      return;
    }
    setActionError("");

    submitSurvey(
      {
        surveyId: form.surveyId,
        answers: sortedQuestions
          .map((q) => {
            if (q.questionType === "SINGLE_CHOICE") {
              const optId = answers[q.questionId]?.trim();
              return optId
                ? { questionId: q.questionId, selectedOptionId: Number(optId) }
                : null;
            }
            if (q.questionType === "MULTI_CHOICE") {
              const optIds = multiAnswers[q.questionId];
              return optIds && optIds.length > 0
                ? { questionId: q.questionId, selectedOptionIds: optIds }
                : null;
            }
            const text = answers[q.questionId]?.trim();
            return text
              ? { questionId: q.questionId, textAnswer: text }
              : null;
          })
          .filter(Boolean) as {
          questionId: number;
          selectedOptionId?: number;
          selectedOptionIds?: number[];
          textAnswer?: string;
        }[],
      },
      {
        onSuccess: (data) => {
          setResult(data);
          if (session.status === "ready") {
            publishNotification(session.user.userId, {
              id: `survey:${form.surveyId}`,
              kind: "survey",
              title: "Đã hoàn thành khảo sát",
              message: `Câu trả lời của bạn đã được ghi nhận.${data.rewardVoucher ? " Phần thưởng đã được hệ thống cấp; xem tại khảo sát." : ""}`,
              href: "/surveys",
            });
          }
        },
        onError: (err) => {
          if (err.message === "UNAUTHORIZED") {
            router.replace(
              `/login?next=${encodeURIComponent("/surveys/" + form.surveyId)}`,
            );
            return;
          }
          setActionError(
            err.message || "Không thể nộp khảo sát. Vui lòng thử lại.",
          );
        },
      },
    );
  }

  const handleCopyRewardCode = async (code: string) => {
    try {
      await navigator.clipboard.writeText(code);
    } catch {
      // Clipboard API may be unavailable in restricted contexts.
    }
    setCopiedRewardCode(true);
    window.setTimeout(() => {
      setCopiedRewardCode(false);
    }, 2000);
  };

  const counts = useMemo(() => {
    let pending = 0;
    let completed = 0;
    for (const item of list) {
      if (item.isCompleted) completed += 1;
      else pending += 1;
    }
    return {
      all: list.length,
      pending,
      completed,
    };
  }, [list]);

  const visible = useMemo(() => {
    const keyword = searchQuery.trim().toLowerCase();
    return list.filter((item) => {
      if (filter === "pending" && item.isCompleted) return false;
      if (filter === "completed" && !item.isCompleted) return false;
      if (!keyword) return true;
      return (
        item.title.toLowerCase().includes(keyword) ||
        (item.description ?? "").toLowerCase().includes(keyword) ||
        (item.rewardVoucherTitle ?? "").toLowerCase().includes(keyword)
      );
    });
  }, [list, filter, searchQuery]);

  /* CHI TIẾT KHẢO SÁT (/surveys/[id]) */
  if (surveyId) {
    const totalQuestions = sortedQuestions.length;
    const progressPercent =
      totalQuestions > 0 ? Math.round((answeredCount / totalQuestions) * 100) : 0;

    return (
      <main className="min-h-[calc(100vh-68px)] bg-[#f7f7f6] px-4 pt-6 pb-14 sm:px-6 sm:pt-10 sm:pb-20">
        <div className="mx-auto max-w-[820px]">
          <Link
            href="/surveys"
            className="mb-5 inline-flex items-center gap-2 rounded-md py-1 text-[13px] font-semibold text-[#475569] no-underline transition-colors duration-150 hover:text-[var(--brand,#bd202d)] focus-visible:outline-2 focus-visible:outline-offset-[3px] focus-visible:outline-[var(--brand,#bd202d)]"
          >
            <ArrowLeftIcon className="h-[15px] w-[15px] shrink-0" />
            <span>Quay lại Khảo sát của tôi</span>
          </Link>

          {error && (
            <div
              className="mb-[18px] flex flex-wrap items-center justify-between gap-[14px] rounded-[14px] border border-[#fecdd3] bg-[#fff1f2] px-[18px] py-[14px] text-[#9f1239]"
              role="alert"
            >
              <div className="flex items-center gap-2.5 text-[13.5px] font-medium">
                <AlertCircleIcon className="h-[15px] w-[15px] shrink-0" />
                <span>{error}</span>
              </div>
              <button
                type="button"
                className="min-h-[34px] cursor-pointer rounded-lg border border-[#fda4af] bg-white px-[14px] py-1.5 text-[12.5px] font-semibold text-[#9f1239] hover:bg-[#ffe4e6]"
                onClick={() => {
                  setActionError("");
                  void refetchDetail();
                }}
              >
                Thử lại
              </button>
            </div>
          )}

          {loading ? (
            <div
              className="flex flex-col gap-[14px]"
              aria-busy="true"
              aria-label="Đang tải biểu mẫu khảo sát"
            >
              <div className="h-[98px] animate-pulse rounded-[20px] bg-gradient-to-r from-[#ececef] via-[#f4f4f6] to-[#ececef] motion-reduce:animate-none" />
              <div className="h-[210px] animate-pulse rounded-[20px] bg-gradient-to-r from-[#ececef] via-[#f4f4f6] to-[#ececef] motion-reduce:animate-none" />
              <div className="h-[210px] animate-pulse rounded-[20px] bg-gradient-to-r from-[#ececef] via-[#f4f4f6] to-[#ececef] motion-reduce:animate-none" />
            </div>
          ) : form ? (
            result ? (
              <section
                className="rounded-[20px] border border-[#e9e9eb] bg-white p-[18px] text-center shadow-[0_16px_50px_rgba(22,23,30,0.035)] sm:px-7 sm:py-9"
                role="status"
              >
                <div
                  className="mx-auto mb-[18px] flex h-[58px] w-[58px] items-center justify-center rounded-2xl border border-[#a7f3d0] bg-[#ecfdf5] text-[#059669]"
                  aria-hidden="true"
                >
                  <CheckCircleIcon className="h-7 w-7" />
                </div>
                <h1 className="m-0 mb-2 text-[22px] font-bold tracking-[-0.02em] text-[var(--ink,#1d1d1f)]">
                  Cảm ơn bạn đã chia sẻ
                </h1>
                <p className="mx-auto mb-[22px] max-w-[460px] text-sm leading-[1.6] text-[#52525b]">
                  {result.message}
                </p>

                {result.rewardVoucher && (
                  <div className="mx-auto mb-6 max-w-[460px] rounded-[14px] border border-[#fda4af] bg-[linear-gradient(155deg,#fff1f2_0%,#ffe4e6_100%)] px-5 py-[18px] text-left">
                    <div className="mb-1.5 flex items-center gap-2 text-[11.5px] font-bold uppercase tracking-[0.08em] text-[#9f1239]">
                      <GiftIcon className="h-[15px] w-[15px] shrink-0" />
                      <span>Phần thưởng khảo sát</span>
                    </div>
                    <h2 className="m-0 mb-3 text-base font-bold text-[#881337]">
                      {result.rewardVoucher.title}
                    </h2>

                    <div className="flex flex-wrap items-center justify-between gap-2.5 rounded-[10px] border border-[#fecdd3] bg-white px-3 py-2">
                      <code className="font-mono text-sm font-bold tracking-[0.06em] text-[var(--brand,#bd202d)]">
                        {result.rewardVoucher.code}
                      </code>
                      <button
                        type="button"
                        onClick={() =>
                          void handleCopyRewardCode(result.rewardVoucher!.code)
                        }
                        className={`inline-flex min-h-[32px] cursor-pointer items-center gap-[5px] rounded-lg border px-[11px] py-[5px] text-xs font-semibold transition-colors ${
                          copiedRewardCode
                            ? "border-[#a7f3d0] bg-[#ecfdf5] text-[#047857]"
                            : "border-[#fecdd3] bg-[#fff1f2] text-[#9f1239] hover:bg-[#ffe4e6]"
                        }`}
                      >
                        {copiedRewardCode ? (
                          <>
                            <CheckIcon className="h-[15px] w-[15px] shrink-0" />
                            <span>Đã chép</span>
                          </>
                        ) : (
                          <>
                            <CopyIcon className="h-[15px] w-[15px] shrink-0" />
                            <span>Sao chép mã</span>
                          </>
                        )}
                      </button>
                    </div>

                    <p className="mt-2.5 text-xs font-medium text-[#9f1239]">
                      Hạn sử dụng: {formatDate(result.rewardVoucher.endDate)}
                    </p>
                  </div>
                )}

                <div className="flex flex-wrap items-center justify-center gap-3">
                  {result.rewardVoucher && (
                    <Link
                      href="/vouchers"
                      className="inline-flex min-h-[40px] cursor-pointer items-center justify-center gap-2 rounded-[10px] border-0 bg-[var(--brand,#bd202d)] px-5 py-[9px] text-[13px] font-semibold text-white no-underline transition-all duration-150 hover:-translate-y-px hover:bg-[var(--brand-hover,#9e1925)] motion-reduce:transition-none"
                    >
                      <TicketIcon className="h-[15px] w-[15px] shrink-0" />
                      <span>Mở ví voucher</span>
                    </Link>
                  )}
                  <Link
                    href="/surveys"
                    className="inline-flex min-h-[40px] cursor-pointer items-center justify-center gap-2 rounded-[10px] border border-[#d4d4d8] bg-white px-[18px] py-[9px] text-[13px] font-semibold text-[var(--ink,#1d1d1f)] no-underline transition-colors duration-150 hover:border-[#a1a1aa] hover:bg-[#f4f4f5]"
                  >
                    <span>Về danh sách khảo sát</span>
                  </Link>
                </div>
              </section>
            ) : (
              <>
                <header className="mb-[18px] rounded-[20px] border border-[#e9e9eb] bg-white p-[18px] shadow-[0_16px_50px_rgba(22,23,30,0.035)] sm:px-7 sm:py-[26px]">
                  <div className="mb-2.5 flex items-center justify-between">
                    <span className="rounded-full bg-[#f4f4f5] px-2.5 py-[3px] text-xs font-semibold text-[#52525b]">
                      {totalQuestions} câu hỏi
                    </span>
                  </div>

                  <h1 className="m-0 mb-2.5 text-[clamp(24px,3.2vw,32px)] font-bold leading-[1.25] tracking-[-0.03em] text-[var(--ink,#1d1d1f)]">
                    {form.title}
                  </h1>
                  {form.description && (
                    <p className="m-0 text-sm leading-[1.65] text-[#52525b]">
                      {form.description}
                    </p>
                  )}

                  {form.rewardVoucherTitle && (
                    <div className="mt-[18px] mb-0 flex items-center gap-2.5 rounded-xl border border-[#fecdd3] bg-[#fff5f5] px-[14px] py-2.5 text-[13px] leading-[1.45] text-[#9f1239]">
                      <span
                        className="inline-flex h-7 w-7 shrink-0 items-center justify-center rounded-lg bg-white shadow-[0_1px_4px_rgba(0,0,0,0.05)]"
                        aria-hidden="true"
                      >
                        <GiftIcon className="h-[15px] w-[15px] shrink-0" />
                      </span>
                      <span>
                        <strong>Phần thưởng khi hoàn thành:</strong>{" "}
                        {form.rewardVoucherTitle}
                      </span>
                    </div>
                  )}

                  {totalQuestions > 0 && (
                    <div className="mt-5 border-t border-[#ececef] pt-4">
                      <div className="mb-2 flex items-center justify-between gap-3 text-[12.5px] font-semibold text-[#475569]">
                        <span>Tiến độ hoàn thành</span>
                        <span className="tabular-nums text-[var(--brand,#bd202d)]">
                          {answeredCount}/{totalQuestions} câu hỏi ({progressPercent}%)
                        </span>
                      </div>
                      <div
                        className="h-[7px] w-full overflow-hidden rounded-full bg-[#f1f5f9]"
                        aria-hidden="true"
                      >
                        <div
                          className="h-full rounded-full bg-[linear-gradient(90deg,#bd202d_0%,#e11d48_100%)] transition-[width] duration-200 ease-out motion-reduce:transition-none"
                          style={{ width: `${progressPercent}%` }}
                        />
                      </div>
                    </div>
                  )}
                </header>

                <form className="flex flex-col gap-4" onSubmit={submit}>
                  {sortedQuestions.map((q, index) => {
                    const sortedOptions = [...q.options].sort(
                      (a, b) => a.orderNum - b.orderNum,
                    );

                    return (
                      <section
                        key={q.questionId}
                        className="rounded-[20px] border border-[#e9e9eb] bg-white p-[18px] shadow-[0_16px_50px_rgba(22,23,30,0.035)] sm:px-[26px] sm:py-6"
                      >
                        <fieldset className="m-0 flex flex-col gap-3 border-0 p-0">
                          <div className="mb-1 flex items-center justify-between gap-2.5">
                            <span className="rounded-md border border-[#fecdd3] bg-[#fff1f2] px-[9px] py-[3px] text-[11px] font-bold uppercase tracking-[0.08em] text-[var(--brand,#bd202d)]">
                              Câu {index + 1}
                            </span>
                            {q.isRequired && (
                              <span className="rounded-full border border-[#fde68a] bg-[#fffbeb] px-2 py-0.5 text-[11px] font-semibold text-[#b45309]">
                                Bắt buộc
                              </span>
                            )}
                          </div>

                          <legend className="m-0 mb-1.5 p-0 text-base font-semibold leading-[1.45] text-[var(--ink,#1d1d1f)]">
                            {q.questionText}
                          </legend>

                          {q.questionType === "SINGLE_CHOICE" ? (
                            <div className="flex flex-col gap-[9px]">
                              {sortedOptions.map((option) => {
                                const selected =
                                  answers[q.questionId] === String(option.optionId);
                                return (
                                  <label
                                    key={option.optionId}
                                    className={`flex min-h-[46px] cursor-pointer items-center gap-3 rounded-xl border px-[14px] py-3 text-sm transition-colors duration-150 ${
                                      selected
                                        ? "border-[var(--brand,#bd202d)] bg-[#fff1f2] font-semibold text-[#9f1239] hover:border-[var(--brand,#bd202d)] hover:bg-[#ffe4e6]"
                                        : "border-[#e2e8f0] bg-white font-medium text-[#334155] hover:border-[#cbd5e1] hover:bg-[#f8fafc]"
                                    }`}
                                  >
                                    <input
                                      type="radio"
                                      name={`q_${q.questionId}`}
                                      value={option.optionId}
                                      className="h-[17px] w-[17px] shrink-0 cursor-pointer accent-[var(--brand,#bd202d)]"
                                      checked={selected}
                                      onChange={(e) =>
                                        setAnswers((a) => ({
                                          ...a,
                                          [q.questionId]: e.target.value,
                                        }))
                                      }
                                    />
                                    <span>{option.optionText}</span>
                                  </label>
                                );
                              })}
                            </div>
                          ) : q.questionType === "MULTI_CHOICE" ? (
                            <div className="flex flex-col gap-[9px]">
                              {sortedOptions.map((option) => {
                                const checked = (
                                  multiAnswers[q.questionId] || []
                                ).includes(option.optionId);
                                return (
                                  <label
                                    key={option.optionId}
                                    className={`flex min-h-[46px] cursor-pointer items-center gap-3 rounded-xl border px-[14px] py-3 text-sm transition-colors duration-150 ${
                                      checked
                                        ? "border-[var(--brand,#bd202d)] bg-[#fff1f2] font-semibold text-[#9f1239] hover:border-[var(--brand,#bd202d)] hover:bg-[#ffe4e6]"
                                        : "border-[#e2e8f0] bg-white font-medium text-[#334155] hover:border-[#cbd5e1] hover:bg-[#f8fafc]"
                                    }`}
                                  >
                                    <input
                                      type="checkbox"
                                      name={`q_${q.questionId}`}
                                      className="h-[17px] w-[17px] shrink-0 cursor-pointer accent-[var(--brand,#bd202d)]"
                                      checked={checked}
                                      onChange={() =>
                                        toggleMultiChoice(
                                          q.questionId,
                                          option.optionId,
                                        )
                                      }
                                    />
                                    <span>{option.optionText}</span>
                                  </label>
                                );
                              })}
                            </div>
                          ) : (
                            <textarea
                              aria-label={q.questionText}
                              required={q.isRequired}
                              maxLength={5000}
                              rows={4}
                              placeholder="Nhập ý kiến hoặc trải nghiệm của bạn..."
                              className="min-h-[110px] w-full resize-y rounded-xl border border-[#cbd5e1] bg-white px-[15px] py-[13px] text-sm leading-[1.55] text-[var(--ink,#1d1d1f)] transition-[border-color,box-shadow] duration-150 focus:border-[var(--brand,#bd202d)] focus:shadow-[0_0_0_3px_rgba(189,32,45,0.12)] focus:outline-none"
                              value={answers[q.questionId] || ""}
                              onChange={(e) =>
                                setAnswers((a) => ({
                                  ...a,
                                  [q.questionId]: e.target.value,
                                }))
                              }
                            />
                          )}
                        </fieldset>
                      </section>
                    );
                  })}

                  <div className="flex flex-col items-stretch justify-between gap-[18px] rounded-[20px] border border-[#e9e9eb] bg-white p-[18px] shadow-[0_16px_50px_rgba(22,23,30,0.035)] sm:flex-row sm:items-center sm:px-6 sm:py-[18px]">
                    <p className="m-0 text-[13px] leading-normal text-[#52525b]">
                      Câu hỏi có nhãn <strong>Bắt buộc</strong> cần được hoàn tất. Sau khi nộp, bạn không thể chỉnh sửa câu trả lời.
                    </p>
                    <button
                      type="submit"
                      className="inline-flex min-h-[44px] w-full cursor-pointer items-center justify-center gap-2 whitespace-nowrap rounded-[11px] border-0 bg-[var(--brand,#bd202d)] px-6 py-2.5 text-sm font-semibold text-white transition-all duration-150 hover:enabled:-translate-y-px hover:enabled:bg-[var(--brand-hover,#9e1925)] focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[var(--brand,#bd202d)] disabled:cursor-wait disabled:opacity-60 motion-reduce:transition-none sm:w-auto"
                      disabled={submitting}
                    >
                      <span>{submitting ? "Đang nộp khảo sát…" : "Nộp khảo sát"}</span>
                      {!submitting && <ArrowRightIcon className="h-[15px] w-[15px] shrink-0" />}
                    </button>
                  </div>
                </form>
              </>
            )
          ) : null}
        </div>
      </main>
    );
  }

  /* DANH SÁCH KHẢO SÁT (/surveys) — BỐ CỤC HEADER + LƯỚI 2 CỘT */
  const hasActiveFilters = filter !== "all" || searchQuery.trim().length > 0;

  return (
    <main className="min-h-[calc(100vh-68px)] bg-[#f7f7f6] px-4 pt-6 pb-14 sm:px-6 sm:pt-10 sm:pb-20">
      <div className="mx-auto max-w-[1020px]">
        <Link
          href="/profile"
          className="mb-5 inline-flex items-center gap-2 rounded-md py-1 text-[13px] font-semibold text-[#475569] no-underline transition-colors duration-150 hover:text-[var(--brand,#bd202d)] focus-visible:outline-2 focus-visible:outline-offset-[3px] focus-visible:outline-[var(--brand,#bd202d)]"
        >
          <ArrowLeftIcon className="h-[15px] w-[15px] shrink-0" />
          <span>Quay lại Hồ sơ cá nhân</span>
        </Link>

        <header className="mb-[22px] flex flex-wrap items-end justify-between gap-5 border-b border-[#e9e9eb] pb-[22px]">
          <div>
            <h1 className="m-0 mb-1.5 text-[clamp(26px,3.2vw,34px)] font-bold leading-[1.18] tracking-[-0.03em] text-[var(--ink,#1d1d1f)]">
              Khảo sát của tôi
            </h1>
            <p className="m-0 text-sm leading-[1.55] text-[#52525b]">
              Trả lời các khảo sát sản phẩm được giao để nhận voucher ưu đãi.
            </p>
          </div>

          <Link
            href="/vouchers"
            className="inline-flex items-center gap-[7px] whitespace-nowrap rounded-full border border-[#e9e9eb] bg-white px-[14px] py-2 text-[13px] font-semibold text-[var(--brand,#bd202d)] no-underline shadow-[0_4px_14px_rgba(22,23,30,0.03)] transition-colors duration-150 hover:border-[#fda4af] hover:bg-[#fff5f5] focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[var(--brand,#bd202d)]"
          >
            <TicketIcon className="h-[15px] w-[15px] shrink-0" />
            <span>Ví voucher của tôi</span>
            <ArrowUpRightIcon className="h-[15px] w-[15px] shrink-0" />
          </Link>
        </header>

        {!loading && loaded && list.length > 0 && (
          <div className="mb-[22px] flex flex-wrap items-center justify-between gap-4">
            <div
              className="flex flex-wrap gap-1.5"
              role="group"
              aria-label="Lọc trạng thái khảo sát"
            >
              {FILTER_OPTIONS.map((opt) => {
                const isActive = filter === opt.key;
                return (
                  <button
                    key={opt.key}
                    type="button"
                    className={`inline-flex min-h-[36px] cursor-pointer items-center gap-[7px] whitespace-nowrap rounded-full border px-[14px] py-1.5 text-[13px] font-semibold transition-colors duration-150 focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[var(--brand,#bd202d)] ${
                      isActive
                        ? "border-[#fda4af] bg-[#fff1f2] text-[var(--brand,#bd202d)] hover:border-[#fb7185] hover:bg-[#ffe4e6] hover:text-[#9f1239]"
                        : "border-[#e9e9eb] bg-white text-[#475569] hover:border-[#d4d4d8] hover:text-[var(--ink,#1d1d1f)]"
                    }`}
                    onClick={() => setFilter(opt.key)}
                    aria-pressed={isActive}
                  >
                    <span>{opt.label}</span>
                    <span
                      className={`inline-flex h-[19px] min-w-[20px] items-center justify-center rounded-full px-1.5 text-[11px] font-bold tabular-nums ${
                        isActive ? "bg-white/85" : "bg-[#0f172a]/[0.06]"
                      }`}
                    >
                      {counts[opt.key]}
                    </span>
                  </button>
                );
              })}
            </div>

            {list.length >= 2 && (
              <div className="relative flex-[1_1_100%] md:max-w-[320px] md:flex-[1_1_240px]">
                <SearchIcon className="pointer-events-none absolute top-1/2 left-[13px] h-[15px] w-[15px] -translate-y-1/2 text-[#64748b]" />
                <input
                  type="search"
                  value={searchQuery}
                  onChange={(e) => setSearchQuery(e.target.value)}
                  placeholder="Tìm khảo sát hoặc phần thưởng..."
                  aria-label="Tìm khảo sát hoặc phần thưởng"
                  className="h-[38px] w-full rounded-full border border-[#e9e9eb] bg-white px-9 text-[13px] text-[var(--ink,#1d1d1f)] transition-[border-color,box-shadow] duration-150 placeholder:text-[#64748b] hover:border-[#d4d4d8] focus:border-[var(--brand,#bd202d)] focus:shadow-[0_0_0_3px_rgba(189,32,45,0.1)] focus:outline-none [&::-webkit-search-cancel-button]:appearance-none"
                />
                {searchQuery && (
                  <button
                    type="button"
                    onClick={() => setSearchQuery("")}
                    className="absolute top-1/2 right-[7px] inline-flex h-[26px] w-[26px] -translate-y-1/2 cursor-pointer items-center justify-center rounded-full border-0 bg-transparent text-[#64748b] hover:bg-[#f4f4f5] hover:text-[var(--ink,#1d1d1f)]"
                    aria-label="Xóa từ khóa tìm kiếm"
                  >
                    <CloseIcon className="h-[15px] w-[15px] shrink-0" />
                  </button>
                )}
              </div>
            )}
          </div>
        )}

        {error && (
          <div
            className="mb-[18px] flex flex-wrap items-center justify-between gap-[14px] rounded-[14px] border border-[#fecdd3] bg-[#fff1f2] px-[18px] py-[14px] text-[#9f1239]"
            role="alert"
          >
            <div className="flex items-center gap-2.5 text-[13.5px] font-medium">
              <AlertCircleIcon className="h-[15px] w-[15px] shrink-0" />
              <span>{error}</span>
            </div>
            <button
              type="button"
              className="min-h-[34px] cursor-pointer rounded-lg border border-[#fda4af] bg-white px-[14px] py-1.5 text-[12.5px] font-semibold text-[#9f1239] hover:bg-[#ffe4e6]"
              onClick={() => {
                setActionError("");
                void refetchList();
              }}
            >
              Thử lại
            </button>
          </div>
        )}

        {loading ? (
          <div
            className="grid grid-cols-1 gap-5 md:grid-cols-2"
            aria-busy="true"
            aria-label="Đang tải danh sách khảo sát"
          >
            <div className="h-[210px] animate-pulse rounded-[20px] bg-gradient-to-r from-[#ececef] via-[#f4f4f6] to-[#ececef] motion-reduce:animate-none" />
            <div className="h-[210px] animate-pulse rounded-[20px] bg-gradient-to-r from-[#ececef] via-[#f4f4f6] to-[#ececef] motion-reduce:animate-none" />
          </div>
        ) : loaded && visible.length === 0 ? (
          <div className="w-full rounded-[20px] border border-[#e9e9eb] bg-white px-6 py-12 text-center shadow-[0_16px_50px_rgba(22,23,30,0.035)]">
            <div className="mx-auto mb-4 flex h-[54px] w-[54px] items-center justify-center rounded-[15px] border border-[#fecdd3] bg-[#fff1f2] text-[var(--brand,#bd202d)]">
              <ClipboardListIcon className="h-6 w-6" />
            </div>
            <h2 className="m-0 mb-2 text-lg font-bold tracking-[-0.02em] text-[var(--ink,#1d1d1f)]">
              {list.length === 0
                ? "Bạn chưa có khảo sát nào"
                : "Không có khảo sát trong mục này"}
            </h2>
            <p className="mx-auto mb-[22px] max-w-[440px] text-[13.5px] leading-[1.6] text-[#52525b]">
              {list.length === 0
                ? "Khi có bài khảo sát sản phẩm mới phù hợp với bạn, danh sách sẽ hiển thị tại đây."
                : "Chuyển sang mục Tất cả hoặc xóa từ khóa tìm kiếm để xem các khảo sát hiện có."}
            </p>

            {hasActiveFilters && list.length > 0 && (
              <button
                type="button"
                onClick={() => {
                  setFilter("all");
                  setSearchQuery("");
                }}
                className="inline-flex min-h-[40px] cursor-pointer items-center justify-center gap-2 rounded-[10px] border border-[#d4d4d8] bg-white px-[18px] py-[9px] text-[13px] font-semibold text-[var(--ink,#1d1d1f)] no-underline transition-colors duration-150 hover:border-[#a1a1aa] hover:bg-[#f4f4f5]"
              >
                Xem tất cả khảo sát ({list.length})
              </button>
            )}
          </div>
        ) : (
          <div className="grid grid-cols-1 gap-5 md:grid-cols-2">
            {visible.map((item) => {
              const isExpired = !item.isCompleted && Boolean(item.isExpired);

              return (
                <article
                  key={item.surveyId}
                  className={`flex flex-col justify-between rounded-[20px] border border-[#e9e9eb] p-6 shadow-[0_16px_50px_rgba(22,23,30,0.035)] transition-all duration-150 hover:border-[#d4d4d8] hover:shadow-[0_16px_50px_rgba(22,23,30,0.06)] motion-reduce:transition-none ${
                    isExpired ? "bg-[#fafafa]" : "bg-white hover:-translate-y-px"
                  }`}
                >
                  <div>
                    <div className="mb-3 flex flex-wrap items-center justify-between gap-3">
                      <span
                        className={`text-[11.5px] font-bold uppercase tracking-[0.04em] ${
                          item.isCompleted
                            ? "text-[#047857]"
                            : isExpired
                              ? "text-[#be123c]"
                              : "text-[#b45309]"
                        }`}
                      >
                        {item.isCompleted
                          ? "Đã hoàn thành"
                          : isExpired
                            ? "Đã hết hạn"
                            : "Chưa thực hiện"}
                      </span>

                      {item.isCompleted && item.completedAt ? (
                        <span className="inline-flex items-center gap-1.5 text-xs font-medium text-[#52525b]">
                          <CalendarIcon className="h-[15px] w-[15px] shrink-0" />
                          <span>Đã nộp {formatDate(item.completedAt)}</span>
                        </span>
                      ) : item.expiredAt ? (
                        <span
                          className={`inline-flex items-center gap-1.5 text-xs ${
                            !isExpired
                              ? "font-semibold text-[#b45309]"
                              : "font-medium text-[#52525b]"
                          }`}
                        >
                          <ClockIcon className="h-[15px] w-[15px] shrink-0" />
                          <span>
                            {isExpired ? "Hết hạn " : "Hạn chót "}
                            {formatDateTime(item.expiredAt)}
                          </span>
                        </span>
                      ) : null}
                    </div>

                    <h2 className="m-0 mb-2 text-lg font-bold leading-[1.38] tracking-[-0.02em] text-[var(--ink,#1d1d1f)]">
                      {item.title}
                    </h2>
                    {item.description && (
                      <p className="m-0 mb-4 text-[13.5px] leading-[1.6] text-[#52525b]">
                        {item.description}
                      </p>
                    )}

                    {item.rewardVoucherTitle && (
                      <div
                        className={`mb-[18px] flex items-center gap-2.5 rounded-xl border px-[14px] py-2.5 text-[13px] leading-[1.45] ${
                          item.isCompleted
                            ? "border-[#a7f3d0] bg-[#ecfdf5] text-[#065f46]"
                            : "border-[#fecdd3] bg-[#fff5f5] text-[#9f1239]"
                        }`}
                      >
                        <span
                          className="inline-flex h-7 w-7 shrink-0 items-center justify-center rounded-lg bg-white shadow-[0_1px_4px_rgba(0,0,0,0.05)]"
                          aria-hidden="true"
                        >
                          <GiftIcon className="h-[15px] w-[15px] shrink-0" />
                        </span>
                        <span>
                          <strong>
                            {item.isCompleted
                              ? "Phần thưởng đã nhận:"
                              : "Phần thưởng:"}
                          </strong>{" "}
                          {item.rewardVoucherTitle}
                        </span>
                      </div>
                    )}
                  </div>

                  <div className="flex flex-col flex-wrap items-stretch justify-between gap-3 border-t border-[#ececef] pt-4 sm:flex-row sm:items-center">
                    {item.isCompleted ? (
                      <>
                        <span className="inline-flex items-center gap-1.5 text-[12.5px] font-medium text-[#475569]">
                          <CheckCircleIcon className="h-[15px] w-[15px] shrink-0" />
                          <span>Đã ghi nhận phản hồi</span>
                        </span>
                        {item.rewardVoucherTitle && (
                          <Link
                            href="/vouchers"
                            className="inline-flex min-h-[36px] items-center justify-center gap-1.5 rounded-[9px] border border-[#a7f3d0] bg-[#ecfdf5] px-[14px] py-[7px] text-[12.5px] font-semibold text-[#047857] no-underline transition-colors duration-150 hover:border-[#6ee7b7] hover:bg-[#d1fae5] sm:ml-auto"
                          >
                            <TicketIcon className="h-[15px] w-[15px] shrink-0" />
                            <span>Xem ví voucher</span>
                          </Link>
                        )}
                      </>
                    ) : isExpired ? (
                      <span className="inline-flex items-center gap-1.5 text-[12.5px] font-medium text-[#475569]">
                        <AlertCircleIcon className="h-[15px] w-[15px] shrink-0" />
                        <span>Đã quá thời hạn thực hiện</span>
                      </span>
                    ) : (
                      <Link
                        href={`/surveys/${item.surveyId}`}
                        className="inline-flex min-h-[40px] w-full items-center justify-center gap-[7px] rounded-[10px] bg-[var(--brand,#bd202d)] px-[18px] py-[9px] text-[13px] font-semibold text-white no-underline transition-all duration-150 hover:-translate-y-px hover:bg-[var(--brand-hover,#9e1925)] focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[var(--brand,#bd202d)] motion-reduce:transition-none"
                      >
                        <span>Bắt đầu khảo sát</span>
                        <ArrowRightIcon className="h-[15px] w-[15px] shrink-0" />
                      </Link>
                    )}
                  </div>
                </article>
              );
            })}
          </div>
        )}
      </div>
    </main>
  );
}
