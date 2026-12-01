import Link from "next/link";

export default function Footer() {
  return (
    <footer className="bg-white text-muted border-t border-border pt-8 pb-5 text-sm">
      <div className="max-w-[1280px] mx-auto px-6 max-md:px-4">
        <div className="grid grid-cols-2 md:grid-cols-4 gap-x-8 gap-y-6 pb-6">
          <div className="col-span-2">
            <Link href="/" className="inline-flex gap-2.5 items-center text-ink text-sm font-extrabold tracking-widest no-underline">
              <span
                className="w-7 h-7 rounded-md bg-brand relative before:content-[''] before:absolute before:top-[6px] before:left-[5px] before:w-[17px] before:h-[5px] before:bg-white after:content-[''] after:absolute after:top-[11px] after:left-[11px] after:w-[5px] after:h-[11px] after:bg-white"
                aria-hidden="true"
              />
              <span>TECHSTOREE</span>
            </Link>
            <p className="leading-relaxed mt-3 text-[13px] text-neutral-600">
              Thiết bị công nghệ. Lựa chọn tinh tế.
              <br />
              Một trải nghiệm giản đơn, dành cho bạn.
            </p>
          </div>
          <div className="col-span-1">
            <h2 className="text-[13px] text-ink mt-0.5 mb-3 font-semibold">Khám phá</h2>
            <ul className="flex flex-col gap-2.5 list-none p-0 m-0 text-[13px]">
              <li>
                <Link href="/products" className="text-muted no-underline transition-colors hover:text-brand">
                  Tất cả sản phẩm
                </Link>
              </li>
              <li>
                <Link href="/products?onSale=true" className="text-muted no-underline transition-colors hover:text-brand">
                  Ưu đãi đang diễn ra
                </Link>
              </li>
              <li>
                <Link href="/cart" className="text-muted no-underline transition-colors hover:text-brand">
                  Giỏ hàng
                </Link>
              </li>
            </ul>
          </div>
          <div className="col-span-1">
            <h2 className="text-[13px] text-ink mt-0.5 mb-3 font-semibold">Tài khoản của bạn</h2>
            <ul className="flex flex-col gap-2.5 list-none p-0 m-0 text-[13px]">
              <li>
                <Link href="/profile" className="text-muted no-underline transition-colors hover:text-brand">
                  Hồ sơ cá nhân
                </Link>
              </li>
              <li>
                <Link href="/orders" className="text-muted no-underline transition-colors hover:text-brand">
                  Lịch sử đơn hàng
                </Link>
              </li>
              <li>
                <Link href="/surveys" className="text-muted no-underline transition-colors hover:text-brand">
                  Khảo sát của tôi
                </Link>
              </li>
            </ul>
          </div>
        </div>
        <div className="flex flex-wrap justify-between gap-2 pt-4 border-t border-[#ececef] text-xs">
          <p>© {new Date().getFullYear()} TechStoree · Dự án học tập</p>
          <p>Thông tin giá và đơn hàng được xác nhận bởi hệ thống.</p>
        </div>
      </div>
    </footer>
  );
}
