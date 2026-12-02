import { NextRequest, NextResponse } from "next/server";
import {
  callBackendWithSession,
  setSessionCookies,
  REMEMBER_COOKIE,
} from "../../../../../lib/auth-server";

export async function POST(
  request: NextRequest,
  context: { params: Promise<{ id: string }> },
) {
  try {
    const { id } = await context.params;
    const voucherId = Number(id);
    if (!Number.isInteger(voucherId) || voucherId <= 0) {
      return NextResponse.json(
        { success: false, message: "Mã voucher không hợp lệ." },
        { status: 400 },
      );
    }

    const { response, renewed } = await callBackendWithSession(
      request,
      `vouchers/${voucherId}/claim`,
      {
        method: "POST",
      },
    );

    const data = await response.json().catch(() => ({
      success: false,
      message:
        response.status === 401
          ? "Vui lòng đăng nhập để lưu voucher."
          : "Máy chủ chưa xử lý được yêu cầu lưu voucher.",
    }));

    const res = NextResponse.json(data, { status: response.status });
    if (renewed) {
      setSessionCookies(
        res,
        renewed,
        request.cookies.get(REMEMBER_COOKIE)?.value === "1",
      );
    }
    return res;
  } catch (err: unknown) {
    const msg = err instanceof Error ? err.message : "Backend unreachable";
    return NextResponse.json({ success: false, message: msg }, { status: 503 });
  }
}
