import { expect, test, type Page } from "@playwright/test";
import { readFileSync } from "node:fs";

/** Opens the page with a stub host that records what the page posts to `webkit.messageHandlers.hydragram`. */
async function openWithStubHost(page: Page) {
  await page.addInitScript(() => {
    const sent: unknown[] = [];
    (window as any).sentToHost = sent;
    (window as any).webkit = { messageHandlers: { hydragram: { postMessage: (m: unknown) => sent.push(m) } } };
  });
  await page.goto("/");
}

const sentToHost = (page: Page) => page.evaluate(() => (window as any).sentToHost);

const load = (page: Page, format: string, content: string | null) =>
  page.evaluate(([format, content]) => (window as any).hydragram.load({ format, content }), [format, content] as const);

const sorgente = (page: Page) => page.getByRole("textbox");
const anteprima = (page: Page) => page.getByTestId("anteprima");

test("a valid Mermaid Sorgente renders an SVG in the Anteprima and reports a successful render", async ({ page }) => {
  await openWithStubHost(page);
  await load(page, "mermaid", "graph TD\nAlpha-->Beta");

  await expect(sorgente(page)).toHaveText("graph TDAlpha-->Beta");
  await expect(anteprima(page).locator("svg")).toContainText("Beta");
  expect(await sentToHost(page)).toContainEqual({ type: "renderState", ok: true });
});

test("editing the Sorgente reports the modified content and re-renders the Anteprima", async ({ page }) => {
  await openWithStubHost(page);
  await load(page, "mermaid", "graph TD\nAlpha-->Beta");
  await expect(anteprima(page).locator("svg")).toContainText("Beta");

  await sorgente(page).click();
  await page.keyboard.press("Meta+ArrowDown");
  await page.keyboard.type("\nBeta-->Gamma");

  await expect.poll(() => sentToHost(page)).toContainEqual({
    type: "contentChanged",
    content: "graph TD\nAlpha-->Beta\nBeta-->Gamma",
  });
  await expect(anteprima(page).locator("svg")).toContainText("Gamma");
});

test("a Documento without Sorgente shows no Sorgente and reports a successful render", async ({ page }) => {
  await openWithStubHost(page);
  await load(page, "excalidraw", null);

  await expect(sorgente(page)).toHaveCount(0);
  expect(await sentToHost(page)).toContainEqual({ type: "renderState", ok: true });
});

const templates = { mermaid: "template.mmd", markdown: "template.md", excalidraw: "template.excalidraw", d2: "template.d2" };

for (const [format, file] of Object.entries(templates)) {
  test(`the ${format} template of Cmd+N opens and renders without error`, async ({ page }) => {
    const content = readFileSync(new URL(`../../Resources/templates/${file}`, import.meta.url), "utf8");
    await openWithStubHost(page);
    await load(page, format, content);

    await expect.poll(() => sentToHost(page)).toContainEqual({ type: "renderState", ok: true });
    expect(await sentToHost(page)).not.toContainEqual(expect.objectContaining({ ok: false }));
    if (format === "mermaid" || format === "d2") await expect(anteprima(page).locator("> svg")).toContainText("Fine");
  });
}

test("an invalid Mermaid Sorgente reports the error line and the Anteprima keeps the last valid render", async ({ page }) => {
  await openWithStubHost(page);
  await load(page, "mermaid", "graph TD\nAlpha-->Beta\nBeta-->Gamma");
  await expect(anteprima(page).locator("svg")).toContainText("Gamma");

  await sorgente(page).getByText("Alpha-->Beta").click();
  await page.keyboard.press("End");
  await page.keyboard.type("[[(");

  await expect.poll(() => sentToHost(page)).toContainEqual(
    expect.objectContaining({ type: "renderState", ok: false, line: 2 }),
  );
  await expect(anteprima(page).locator("svg")).toContainText("Gamma");
  await expect(anteprima(page)).toHaveAttribute("data-state", "error");
});

test("the error line of a Mermaid Sorgente with frontmatter counts the frontmatter lines", async ({ page }) => {
  await openWithStubHost(page);
  await load(page, "mermaid", "---\ntitle: Esempio\n---\ngraph TD\nAlpha-->Beta[[(\nBeta-->Gamma");

  await expect.poll(() => sentToHost(page)).toContainEqual(
    expect.objectContaining({ type: "renderState", ok: false, line: 5 }),
  );
});

test("an invalid Mermaid Sorgente marks the error line in the Sorgente", async ({ page }) => {
  await openWithStubHost(page);
  await load(page, "mermaid", "graph TD\nAlpha-->Beta[[(\nBeta-->Gamma");

  const marker = page.locator(".cm-lint-marker-error");
  await expect(marker).toHaveCount(1);
  const markerBox = await marker.boundingBox();
  const line2Box = await page.locator(".cm-line").nth(1).boundingBox();
  expect(markerBox!.y + markerBox!.height / 2).toBeGreaterThan(line2Box!.y);
  expect(markerBox!.y + markerBox!.height / 2).toBeLessThan(line2Box!.y + line2Box!.height);
});

test("zooming and panning the Anteprima moves the diagram without changing the Sorgente", async ({ page }) => {
  await openWithStubHost(page);
  await load(page, "mermaid", "graph TD\nAlpha-->Beta");
  const svg = anteprima(page).locator("svg");
  await expect(svg).toContainText("Beta");
  const before = (await svg.boundingBox())!;

  await page.mouse.move(before.x + before.width / 2, before.y + before.height / 2);
  await page.keyboard.down("Meta");
  await page.mouse.wheel(0, -200);
  await page.keyboard.up("Meta");
  await expect.poll(async () => (await svg.boundingBox())!.width).toBeGreaterThan(before.width * 1.2);

  const zoomed = (await svg.boundingBox())!;
  const from = { x: before.x + before.width / 2, y: before.y + before.height / 2 };
  await page.mouse.move(from.x, from.y);
  await page.mouse.down();
  await page.mouse.move(from.x + 50, from.y + 30, { steps: 5 });
  await page.mouse.up();
  await expect.poll(async () => (await svg.boundingBox())!.x).toBeCloseTo(zoomed.x + 50, 0);

  await expect(sorgente(page)).toHaveText("graph TDAlpha-->Beta");
  expect(await sentToHost(page)).not.toContainEqual(expect.objectContaining({ type: "contentChanged" }));
});

test("a valid D2 Sorgente renders an SVG in the Anteprima and reports a successful render", async ({ page }) => {
  await openWithStubHost(page);
  await load(page, "d2", "Alpha -> Beta");

  await expect(anteprima(page).locator("> svg")).toContainText("Beta", { timeout: 15_000 });
  expect(await sentToHost(page)).toContainEqual({ type: "renderState", ok: true });
});

test("an invalid D2 Sorgente reports the error line and the Anteprima keeps the last valid render", async ({ page }) => {
  await openWithStubHost(page);
  await load(page, "d2", "Alpha -> Beta\nGamma\nDelta");
  await expect(anteprima(page).locator("> svg")).toContainText("Gamma", { timeout: 15_000 });

  await sorgente(page).getByText("Gamma").click();
  await page.keyboard.press("End");
  await page.keyboard.type(".shape: nonsense");

  await expect.poll(() => sentToHost(page)).toContainEqual(
    expect.objectContaining({ type: "renderState", ok: false, line: 2 }),
  );
  await expect(anteprima(page).locator("> svg")).toContainText("Gamma");
  await expect(anteprima(page)).toHaveAttribute("data-state", "error");
});

const d2Asset = /\/assets\/d2-[^/]*\.(js|wasm)$/;

test("a non-D2 Documento does not load the D2 WASM", async ({ page }) => {
  const requests: string[] = [];
  page.on("request", (request) => requests.push(request.url()));
  await openWithStubHost(page);
  await load(page, "mermaid", "graph TD\nAlpha-->Beta");
  await expect(anteprima(page).locator("svg")).toContainText("Beta");

  expect(requests.filter((url) => d2Asset.test(url))).toEqual([]);
});

test("a D2 Documento loads the D2 WASM and reports a successful render only once the SVG exists", async ({ page }) => {
  const requests: string[] = [];
  page.on("request", (request) => requests.push(request.url()));
  await openWithStubHost(page);
  await page.evaluate(() => {
    const handler = (window as any).webkit.messageHandlers.hydragram;
    const post = handler.postMessage;
    (window as any).okWithoutSvg = false;
    handler.postMessage = (m: any) => {
      if (m.type === "renderState" && m.ok && !document.querySelector("[data-testid=anteprima] > svg")) (window as any).okWithoutSvg = true;
      post(m);
    };
  });
  await load(page, "d2", "Alpha -> Beta");

  await expect.poll(() => sentToHost(page), { timeout: 15_000 }).toContainEqual({ type: "renderState", ok: true });
  expect(await page.evaluate(() => (window as any).okWithoutSvg)).toBe(false);
  expect(requests.filter((url) => url.endsWith(".wasm") && d2Asset.test(url))).toHaveLength(1);
});
