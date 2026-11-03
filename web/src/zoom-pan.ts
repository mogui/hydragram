/** Zoom and pan of the Anteprima: they move only the rendered SVG, never the Sorgente. */
export function zoomPan(anteprima: HTMLElement) {
  let scale = 1;
  let x = 0;
  let y = 0;

  const svg = () => anteprima.querySelector("svg");
  const apply = () => {
    const el = svg();
    if (el) el.style.transform = `translate(${x}px, ${y}px) scale(${scale})`;
  };

  function zoomAt(clientX: number, clientY: number, nextScale: number) {
    const el = svg();
    if (!el) return;
    nextScale = Math.min(10, Math.max(0.1, nextScale));
    const rect = el.getBoundingClientRect();
    // Untransformed origin of the SVG, then keep the point under the cursor fixed.
    const originX = rect.left - x;
    const originY = rect.top - y;
    const localX = (clientX - originX - x) / scale;
    const localY = (clientY - originY - y) / scale;
    x = clientX - originX - localX * nextScale;
    y = clientY - originY - localY * nextScale;
    scale = nextScale;
    apply();
  }

  anteprima.addEventListener(
    "wheel",
    (event) => {
      event.preventDefault();
      if (event.ctrlKey || event.metaKey) {
        zoomAt(event.clientX, event.clientY, scale * Math.exp(-event.deltaY / 200));
      } else {
        x -= event.deltaX;
        y -= event.deltaY;
        apply();
      }
    },
    { passive: false },
  );

  // WebKit trackpad pinch.
  let gestureBase = 1;
  anteprima.addEventListener("gesturestart", (event) => {
    event.preventDefault();
    gestureBase = scale;
  });
  anteprima.addEventListener("gesturechange", (event: any) => {
    event.preventDefault();
    zoomAt(event.clientX, event.clientY, gestureBase * event.scale);
  });

  anteprima.addEventListener("pointerdown", (event) => {
    if (event.button !== 0) return;
    event.preventDefault();
    anteprima.setPointerCapture(event.pointerId);
    let lastX = event.clientX;
    let lastY = event.clientY;
    const move = (e: PointerEvent) => {
      x += e.clientX - lastX;
      y += e.clientY - lastY;
      lastX = e.clientX;
      lastY = e.clientY;
      apply();
    };
    const up = () => {
      anteprima.removeEventListener("pointermove", move);
      anteprima.removeEventListener("pointerup", up);
    };
    anteprima.addEventListener("pointermove", move);
    anteprima.addEventListener("pointerup", up);
  });

  const reset = () => {
    scale = 1;
    x = 0;
    y = 0;
    apply();
  };
  anteprima.addEventListener("dblclick", reset);

  /** `reset` on load; `apply` after every re-render keeps the current zoom and pan. */
  return { reset, apply };
}
