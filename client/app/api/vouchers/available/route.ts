import { NextRequest, NextResponse } from "next/server";
import {
  backendApiRequest,
  callBackendWithSession,
  setSessionCookies,
  REMEMBER_COOKIE,
} from "../../../../lib/auth-server";

export async function GET(request: NextRequest) {
  try {
    const { response, renewed } = await callBackendWithSession(
      request,
      "vouchers/available",
      { method: "GET" },
    );

    if (response.status === 401) {
      const anon = await backendApiRequest<unknown[]>("vouchers/available", {
        method: "GET",
      });
      return NextResponse.json(
        anon.body ?? {
          success: false,
          message: "Không thể tải danh sách voucher công khai.",
          data: [],
        },
        { status: anon.response.status },
      );
    }

    const body = await response.json().catch(() => null);
    const result = NextResponse.json(
      body ?? {
        success: false,
        message: "Không thể tải danh sách voucher công khai.",
        data: [],
      },
      { status: response.status, headers: { "Cache-Control": "no-store" } },
    );
    if (renewed) {
      setSessionCookies(
        result,
        renewed,
        request.cookies.get(REMEMBER_COOKIE)?.value === "1",
      );
    }
    return result;
  } catch (err: unknown) {
    const msg = err instanceof Error ? err.message : "Backend unreachable";
    return NextResponse.json(
      { success: false, message: msg, data: [] },
      { status: 503 },
    );
  }
}
