/**
 * Hiệu ứng hình ảnh sản phẩm bay êm theo đường cong parabol vào nút Giỏ hàng trên Header.
 */
export function flyToCart(
  sourceEl: HTMLElement | null,
  imageUrl?: string | null
): void {
  if (typeof window === "undefined" || !sourceEl) return;

  if (window.matchMedia?.("(prefers-reduced-motion: reduce)").matches) {
    return;
  }

  const targetEl = document.getElementById("header-cart-button");
  if (!targetEl) return;

  const sourceRect = sourceEl.getBoundingClientRect();
  const targetRect = targetEl.getBoundingClientRect();
  if (sourceRect.width === 0 || targetRect.width === 0) return;

  const size = 72;
  const startX = sourceRect.left + sourceRect.width / 2 - size / 2;
  const startY = sourceRect.top + sourceRect.height / 2 - size / 2;
  const endX = targetRect.left + targetRect.width / 2 - size / 2;
  const endY = targetRect.top + targetRect.height / 2 - size / 2;

  const dx = endX - startX;
  const dy = endY - startY;

  const flyer = document.createElement("div");
  flyer.setAttribute("aria-hidden", "true");
  Object.assign(flyer.style, {
    position: "fixed",
    left: `${startX}px`,
    top: `${startY}px`,
    width: `${size}px`,
    height: `${size}px`,
    borderRadius: "18px",
    backgroundColor: "#ffffff",
    border: "1.5px solid rgba(189, 32, 45, 0.3)",
    boxShadow: "0 14px 32px rgba(0, 0, 0, 0.14)",
    display: "flex",
    alignItems: "center",
    justifyContent: "center",
    padding: "6px",
    overflow: "hidden",
    pointerEvents: "none",
    zIndex: "9999",
    willChange: "transform, opacity",
  });

  if (imageUrl) {
    const img = document.createElement("img");
    img.src = imageUrl;
    img.alt = "";
    Object.assign(img.style, {
      width: "100%",
      height: "100%",
      objectFit: "contain",
      borderRadius: "12px",
    });
    img.onerror = () => {
      img.remove();
      flyer.style.backgroundColor = "#bd202d";
    };
    flyer.appendChild(img);
  } else {
    flyer.style.backgroundColor = "#bd202d";
  }

  document.body.appendChild(flyer);

  const cleanup = () => {
    if (flyer.parentNode) {
      flyer.parentNode.removeChild(flyer);
    }
  };

  if (typeof flyer.animate !== "function") {
    cleanup();
    return;
  }

  const animation = flyer.animate(
    [
      {
        transform: "translate3d(0, 0, 0) scale(1)",
        opacity: 0.96,
      },
      {
        transform: `translate3d(${dx * 0.18}px, ${dy * 0.12 - 28}px, 0) scale(0.9)`,
        opacity: 1,
        offset: 0.22,
      },
      {
        transform: `translate3d(${dx * 0.45}px, ${dy * 0.36 - 42}px, 0) scale(0.7)`,
        opacity: 0.98,
        offset: 0.48,
      },
      {
        transform: `translate3d(${dx * 0.78}px, ${dy * 0.75 - 16}px, 0) scale(0.42)`,
        opacity: 0.9,
        offset: 0.78,
      },
      {
        transform: `translate3d(${dx * 0.95}px, ${dy * 0.95}px, 0) scale(0.22)`,
        opacity: 0.65,
        offset: 0.93,
      },
      {
        transform: `translate3d(${dx}px, ${dy}px, 0) scale(0.12)`,
        opacity: 0,
      },
    ],
    {
      duration: 1150,
      easing: "cubic-bezier(0.37, 0, 0.2, 1)",
      fill: "forwards",
    }
  );

  const fallbackTimer = window.setTimeout(cleanup, 1400);

  animation.onfinish = () => {
    window.clearTimeout(fallbackTimer);
    cleanup();
    targetEl.animate?.(
      [
        { transform: "scale(1)" },
        { transform: "scale(1.12)" },
        { transform: "scale(0.97)" },
        { transform: "scale(1)" },
      ],
      { duration: 450, easing: "cubic-bezier(0.22, 1, 0.36, 1)" }
    );
  };

  animation.oncancel = () => {
    window.clearTimeout(fallbackTimer);
    cleanup();
  };
}
