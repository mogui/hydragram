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

test("a Markdown Sorgente renders GFM tables, task lists, strikethrough and autolinks in the Anteprima testo", async ({ page }) => {
  await openWithStubHost(page);
  await load(page, "markdown", "| A | B |\n|---|---|\n| uno | due |\n\n- [x] fatto\n- [ ] da fare\n\n~~vecchio~~ https://example.com");

  const testo = anteprima(page);
  await expect(testo.getByRole("table").getByRole("cell", { name: "due" })).toBeVisible();
  await expect(testo.getByRole("checkbox")).toHaveCount(2);
  await expect(testo.getByRole("checkbox").first()).toBeChecked();
  await expect(testo.locator("s, del")).toHaveText("vecchio");
  await expect(testo.getByRole("link", { name: "https://example.com" })).toHaveAttribute("href", "https://example.com");
  expect(await sentToHost(page)).toContainEqual({ type: "renderState", ok: true });
});

test("a Markdown Sorgente renders footnotes and GitHub callouts in the Anteprima testo", async ({ page }) => {
  await openWithStubHost(page);
  await load(page, "markdown", "Testo con nota[^1].\n\n> [!WARNING]\n> Attenzione qui.\n\n[^1]: La nota.");

  const testo = anteprima(page);
  await expect(testo.getByRole("link", { name: "1" })).toHaveAttribute("href", /^#fn/);
  await expect(testo.getByText("La nota.")).toBeVisible();
  await expect(testo.locator(".markdown-alert-warning")).toContainText("Warning");
  await expect(testo.locator(".markdown-alert-warning")).toContainText("Attenzione qui.");
});

test("a Markdown Sorgente renders inline and display math with KaTeX", async ({ page }) => {
  await openWithStubHost(page);
  await load(page, "markdown", "Energia $E=mc^2$.\n\n$$\n\\frac{a}{b}\n$$");

  const testo = anteprima(page);
  await expect(testo.locator(".katex")).toHaveCount(2);
  await expect(testo.locator(".katex-display .mfrac")).toHaveCount(1);
  await expect(testo).not.toContainText("$");
});

test("the YAML frontmatter of a Markdown Sorgente is hidden in the Anteprima testo", async ({ page }) => {
  await openWithStubHost(page);
  await load(page, "markdown", "---\ntitle: Segreto\ntags: [a]\n---\n# Visibile");

  await expect(anteprima(page).getByRole("heading", { name: "Visibile" })).toBeVisible();
  await expect(anteprima(page)).not.toContainText("Segreto");
});

test("a fenced code block in a Markdown Sorgente is highlighted with highlight.js", async ({ page }) => {
  await openWithStubHost(page);
  await load(page, "markdown", "```js\nconst x = 1;\n```");

  const codice = anteprima(page).locator("pre code");
  await expect(codice).toHaveText("const x = 1;");
  await expect(codice.locator(".hljs-keyword")).toHaveText("const");
});

test("raw HTML in a Markdown Sorgente is kept but no script, event handler or javascript: link survives", async ({ page }) => {
  await openWithStubHost(page);
  await load(
    page,
    "markdown",
    '<details><summary>Apri</summary>dentro</details>\n\n<script>window.attacco = 1</script>\n\n<img src="x" onerror="window.attacco = 2">\n\n<a href="javascript:window.attacco = 3" onclick="window.attacco = 4">clic</a>\n\n[md](javascript:alert(1))',
  );

  const testo = anteprima(page);
  await expect(testo.locator("details summary")).toHaveText("Apri");
  await expect(testo.locator("script")).toHaveCount(0);
  const handlers = await testo.evaluate((el) =>
    [...el.querySelectorAll("*")].flatMap((n) => [...n.attributes].map((a) => a.name)).filter((name) => name.startsWith("on")),
  );
  expect(handlers).toEqual([]);
  const hrefs = await testo.locator("a").evaluateAll((links) => links.map((a) => a.getAttribute("href") ?? ""));
  expect(hrefs.filter((href) => href.trim().toLowerCase().startsWith("javascript:"))).toEqual([]);
  expect(await page.evaluate(() => (window as any).attacco)).toBeUndefined();
});

test("a Markdown Sorgente is syntax highlighted", async ({ page }) => {
  await openWithStubHost(page);
  await load(page, "markdown", "# Titolo\n\nTesto.");

  const titolo = sorgente(page).getByText("Titolo");
  const testo = sorgente(page).getByText("Testo.");
  const peso = (el: Element) => getComputedStyle(el).fontWeight;
  await expect.poll(async () => (await titolo.evaluate(peso)) !== (await testo.evaluate(peso))).toBe(true);
});
