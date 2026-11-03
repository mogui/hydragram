import { expect, test, type Page } from "@playwright/test";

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
