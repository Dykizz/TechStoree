import { NextResponse } from "next/server";
import { backendApiRequest } from "../../../../lib/auth-server";

export async function GET() {
  try {
    const { response, body } = await backendApiRequest<unknown[]>(
      "vouchers/available",
      {
        method: "GET",
      },
    );

    const data = body ?? {
      success: false,
      message: "Không thể tải danh sách voucher công khai.",
      data: [],
    };

    return NextResponse.json(data, { status: response.status });
  } catch (err: unknown) {
    const msg = err instanceof Error ? err.message : "Backend unreachable";
    return NextResponse.json(
      { success: false, message: msg, data: [] },
      { status: 503 },
    );
  }
}
