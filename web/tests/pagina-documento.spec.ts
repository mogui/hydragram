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

const load = (page: Page, format: string, content: string | null, layout = "affiancato") =>
  page.evaluate(
    ([format, content, layout]) => (window as any).hydragram.load({ format, content, layout }),
    [format, content, layout] as const,
  );

const setLayout = (page: Page, layout: string) =>
  page.evaluate((layout) => (window as any).hydragram.setLayout(layout), layout);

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

const reload = (page: Page, content: string, changedLines: number[]) =>
  page.evaluate(([content, changedLines]) => (window as any).hydragram.reload({ content, changedLines }), [content, changedLines] as const);

const righeCambiate = (page: Page) => page.locator("[data-riga-cambiata]");

test("a Ricarica replaces the Sorgente and highlights the changed lines for a few seconds", async ({ page }) => {
  await openWithStubHost(page);
  await load(page, "mermaid", "graph TD\nAlpha-->Beta\nBeta-->Gamma");

  await reload(page, "graph TD\nAlpha-->Delta\nBeta-->Gamma\nGamma-->Omega", [2, 4]);

  await expect(righeCambiate(page)).toHaveText(["Alpha-->Delta", "Gamma-->Omega"]);
  await expect(anteprima(page).locator("svg")).toContainText("Omega");
  await expect(righeCambiate(page)).toHaveCount(0, { timeout: 5000 });
});

test("a Ricarica keeps the cursor and the scroll position and is not reported as a modification", async ({ page }) => {
  await openWithStubHost(page);
  const lines = Array.from({ length: 200 }, (_, i) => `N${i}-->N${i + 1}`);
  await load(page, "mermaid", ["graph TD", ...lines].join("\n"));
  await page.getByText("N0-->N1", { exact: true }).click();
  await page.keyboard.press("Home");
  const scroller = page.locator(".cm-scroller");
  await scroller.evaluate((el) => (el.scrollTop = 1500));
  const scrollTop = await scroller.evaluate((el) => el.scrollTop);

  const reloaded = ["graph TD", ...lines.slice(0, 150), "Changed-->Line", ...lines.slice(151)].join("\n");
  await reload(page, reloaded, [152]);

  expect(await scroller.evaluate((el) => el.scrollTop)).toBe(scrollTop);
  expect(await sentToHost(page)).not.toContainEqual(expect.objectContaining({ type: "contentChanged" }));
  await page.keyboard.type("X");
  await expect.poll(() => sentToHost(page)).toContainEqual({
    type: "contentChanged",
    content: reloaded.replace("N0-->N1", "XN0-->N1"),
  });
});

test("Cmd+Z after a Ricarica reports the previous content", async ({ page }) => {
  await openWithStubHost(page);
  await load(page, "mermaid", "graph TD\nAlpha-->Beta");
  await sorgente(page).click();

  await reload(page, "graph TD\nAlpha-->Gamma", [2]);
  await page.keyboard.press("Meta+z");

  await expect.poll(() => sentToHost(page)).toContainEqual({ type: "contentChanged", content: "graph TD\nAlpha-->Beta" });
});

test("setting the Layout from the host shows and hides Sorgente and Anteprima", async ({ page }) => {
  await openWithStubHost(page);
  await load(page, "mermaid", "graph TD\nAlpha-->Beta");
  await expect(sorgente(page)).toBeVisible();
  await expect(anteprima(page)).toBeVisible();

  await setLayout(page, "anteprima");
  await expect(sorgente(page)).toBeHidden();
  await expect(anteprima(page)).toBeVisible();

  await setLayout(page, "sorgente");
  await expect(sorgente(page)).toBeVisible();
  await expect(anteprima(page)).toBeHidden();

  await setLayout(page, "affiancato");
  await expect(sorgente(page)).toBeVisible();
  await expect(anteprima(page)).toBeVisible();
});

test("a Documento opens in the Layout the host loads it with", async ({ page }) => {
  await openWithStubHost(page);
  await load(page, "mermaid", "graph TD\nAlpha-->Beta", "anteprima");

  await expect(anteprima(page).locator("svg")).toContainText("Beta");
  await expect(sorgente(page)).toBeHidden();
});

const templates = { mermaid: "template.mmd", markdown: "template.md", excalidraw: "template.excalidraw" };

for (const [format, file] of Object.entries(templates)) {
  test(`the ${format} template of Cmd+N opens and renders without error`, async ({ page }) => {
    const content = readFileSync(new URL(`../../Resources/templates/${file}`, import.meta.url), "utf8");
    await openWithStubHost(page);
    await load(page, format, content);

    await expect.poll(() => sentToHost(page)).toContainEqual({ type: "renderState", ok: true });
    expect(await sentToHost(page)).not.toContainEqual(expect.objectContaining({ ok: false }));
    if (format === "mermaid") await expect(anteprima(page).locator("svg")).toContainText("Fine");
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

test("a Ricarica after zooming keeps the zoom and pan of the Anteprima", async ({ page }) => {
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
  const transform = await svg.evaluate((el) => (el as SVGElement).style.transform);

  await reload(page, "graph TD\nAlpha-->Bexa", [2]);

  await expect(svg).toContainText("Bexa");
  expect(await svg.evaluate((el) => (el as SVGElement).style.transform)).toBe(transform);
  const after = (await svg.boundingBox())!;
  expect(after.x).toBeCloseTo(zoomed.x, 0);
  expect(after.y).toBeCloseTo(zoomed.y, 0);
  expect(after.width).toBeCloseTo(zoomed.width, -1);
});
