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
