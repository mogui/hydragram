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

const load = (
  page: Page,
  format: string,
  content: string | null,
  layout = "affiancato",
  folder: string | null = null,
  aspetto = "chiaro",
  soloAnteprima: Record<string, string> = {},
) =>
  page.evaluate(
    ([format, content, layout, folder, aspetto, soloAnteprima]) =>
      (window as any).hydragram.load({ format, content, layout, folder, aspetto, soloAnteprima }),
    [format, content, layout, folder, aspetto, soloAnteprima] as const,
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

const templates = {
  mermaid: "template.mmd",
  plantuml: "template.puml",
  dot: "template.gv",
  markdown: "template.md",
  excalidraw: "template.excalidraw",
  d2: "template.d2",
};

for (const [format, file] of Object.entries(templates)) {
  test(`the ${format} template of Cmd+N opens and renders without error`, async ({ page }) => {
    const content = readFileSync(new URL(`../../Resources/templates/${file}`, import.meta.url), "utf8");
    await openWithStubHost(page);
    await load(page, format, content);

    await expect.poll(() => sentToHost(page)).toContainEqual({ type: "renderState", ok: true });
    expect(await sentToHost(page)).not.toContainEqual(expect.objectContaining({ ok: false }));
    if (["mermaid", "plantuml", "dot", "d2"].includes(format)) await expect(anteprima(page).locator("> svg")).toContainText("Fine");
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

test("a valid PlantUML Sorgente renders an SVG in the Anteprima and reports a successful render", async ({ page }) => {
  await openWithStubHost(page);
  await load(page, "plantuml", "@startuml\nAlice -> Bob : ciao\n@enduml");

  await expect(anteprima(page).locator("svg")).toContainText("Bob");
  expect(await sentToHost(page)).toContainEqual({ type: "renderState", ok: true });
});

const lastRenderState = async (page: Page) =>
  ((await sentToHost(page)) as any[]).filter((m) => m.type === "renderState").at(-1);

test("an invalid PlantUML Sorgente reports the error line and the Anteprima keeps the last valid render", async ({ page }) => {
  await openWithStubHost(page);
  await load(page, "plantuml", "@startuml\nAlice -> Bob : ciao\nBob -> Carol\n@enduml");
  await expect(anteprima(page).locator("svg")).toContainText("Carol");

  await sorgente(page).getByText("Alice -> Bob : ciao").click();
  await page.keyboard.press("End");
  await page.keyboard.type("\nfoo bar ((");

  await expect.poll(() => lastRenderState(page)).toMatchObject({ type: "renderState", ok: false, line: 3 });
  await expect(anteprima(page).locator("svg")).toContainText("Carol");
  await expect(anteprima(page)).toHaveAttribute("data-state", "error");
});

test("a PlantUML !include of the standard library reports that it is not included, on its line", async ({ page }) => {
  await openWithStubHost(page);
  await load(page, "plantuml", "@startuml\nAlice -> Bob\n!include <C4/C4_Context>\n@enduml");

  await expect.poll(() => lastRenderState(page)).toEqual({
    type: "renderState",
    ok: false,
    line: 3,
    message: "Libreria standard PlantUML non inclusa: <C4/C4_Context>",
  });
});

test("a PlantUML !include of a local file reports that it is not supported, on its line", async ({ page }) => {
  await openWithStubHost(page);
  await load(page, "plantuml", "@startuml\n!include styles/common.puml\nAlice -> Bob\n@enduml");

  await expect.poll(() => lastRenderState(page)).toEqual({
    type: "renderState",
    ok: false,
    line: 2,
    message: "Inclusione di file non supportata: styles/common.puml",
  });
});

test("a valid Graphviz DOT Sorgente renders an SVG in the Anteprima and reports a successful render", async ({ page }) => {
  await openWithStubHost(page);
  await load(page, "dot", "digraph {\n  Alfa -> Beta\n}");

  await expect(anteprima(page).locator("svg")).toContainText("Beta");
  expect(await sentToHost(page)).toContainEqual({ type: "renderState", ok: true });
});

test("an invalid Graphviz DOT Sorgente reports the error line and the Anteprima keeps the last valid render", async ({ page }) => {
  await openWithStubHost(page);
  await load(page, "dot", "digraph {\n  Alfa -> Beta\n  Beta -> Gamma\n}");
  await expect(anteprima(page).locator("svg")).toContainText("Gamma");

  await sorgente(page).getByText("Alfa -> Beta").click();
  await page.keyboard.press("End");
  await page.keyboard.type(" [color=");

  await expect.poll(() => lastRenderState(page)).toMatchObject({ type: "renderState", ok: false, line: 2 });
  await expect(anteprima(page).locator("svg")).toContainText("Gamma");
  await expect(anteprima(page)).toHaveAttribute("data-state", "error");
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

test("diagram blocks in a Markdown Sorgente render inline and a broken block shows its own error while the others render", async ({ page }) => {
  await openWithStubHost(page);
  await load(
    page,
    "markdown",
    [
      "# Diagrammi",
      "```mermaid\ngraph TD\nAlfa-->Beta\n```",
      "```plantuml\n@startuml\nAlice -> Bob : ciao\n@enduml\n```",
      "```dot\ndigraph { Uno -> Due }\n```",
      "```d2\nSu -> Giu\n```",
      "```mermaid\ngraph TD\nA-->\n```",
    ].join("\n\n"),
  );

  const testo = anteprima(page);
  await expect(testo.locator("svg").filter({ hasText: "Beta" })).toHaveCount(1);
  await expect(testo.locator("svg").filter({ hasText: "Bob" })).toHaveCount(1);
  await expect(testo.locator("svg").filter({ hasText: "Due" })).toHaveCount(1);
  await expect(testo.locator("svg").filter({ hasText: "Giu" }).first()).toBeVisible({ timeout: 30_000 });
  await expect(testo.getByText(/^Riga 24: /)).toHaveCount(1);
  expect(await sentToHost(page)).not.toContainEqual(expect.objectContaining({ ok: false }));
});

test("a Markdown Sorgente without a D2 block never loads the D2 renderer", async ({ page }) => {
  const richieste: string[] = [];
  page.on("request", (request) => richieste.push(request.url()));
  await openWithStubHost(page);
  await load(page, "markdown", "```mermaid\ngraph TD\nAlfa-->Beta\n```\n\n```dot\ndigraph { Uno -> Due }\n```");

  await expect(anteprima(page).locator("svg").filter({ hasText: "Due" })).toHaveCount(1);
  await expect(anteprima(page).locator("svg").filter({ hasText: "Beta" })).toHaveCount(1);
  expect(richieste.filter((url) => /\/d2-[^/]*\.(js|wasm)$/.test(url))).toEqual([]);
});

test("links in the Anteprima testo are posted to the host as web or file links, anchors stay in the page", async ({ page }) => {
  await openWithStubHost(page);
  await load(
    page,
    "markdown",
    "[sito](https://example.com/pagina) [diagramma](altro.mmd#sezione) [pdf](sub/file%20uno.pdf) [nota](#fine)\n\n## Fine",
    "affiancato",
    "file:///tmp/docs/",
  );

  const testo = anteprima(page);
  for (const name of ["sito", "diagramma", "pdf", "nota"]) await testo.getByRole("link", { name }).click();

  const links = (await sentToHost(page)).filter((m: any) => m.type === "openLink");
  expect(links).toEqual([
    { type: "openLink", kind: "web", url: "https://example.com/pagina" },
    { type: "openLink", kind: "file", url: "file:///tmp/docs/altro.mmd" },
    { type: "openLink", kind: "file", url: "file:///tmp/docs/sub/file%20uno.pdf" },
  ]);
  expect(page.url()).toMatch(/^http:\/\/localhost:\d+\/(#fine)?$/);
});

test("relative images load from the Documento's folder and remote images show their alt text without a network request", async ({ page }) => {
  const richieste: string[] = [];
  page.on("request", (request) => richieste.push(request.url()));
  await openWithStubHost(page);
  await load(
    page,
    "markdown",
    '![logo](img/logo%20uno.png)\n\n<img src="../altro.svg" alt="html">\n\n![remoto](https://example.com/x.png)',
    "affiancato",
    "file:///tmp/docs/",
  );

  const testo = anteprima(page);
  await expect(testo.getByRole("img", { name: "logo" })).toHaveAttribute("src", "app://file/tmp/docs/img/logo%20uno.png");
  await expect(testo.getByRole("img", { name: "html" })).toHaveAttribute("src", "app://file/tmp/altro.svg");
  await expect(testo.getByRole("img", { name: "remoto" })).toHaveCount(0);
  await expect(testo).toContainText("remoto");
  expect(richieste.filter((url) => url.includes("example.com"))).toEqual([]);
});

const paragrafi = Array.from({ length: 200 }, (_, i) => `Paragrafo ${i + 1}`).join("\n\n");

/** Number of the first "Paragrafo N" visible at the top of `scroller`. */
const primoParagrafoVisibile = (page: Page, scroller: string, righe: string) =>
  page.evaluate(
    ([scroller, righe]) => {
      const top = document.querySelector(scroller)!.getBoundingClientRect().top;
      const visibile = [...document.querySelectorAll(righe)].find(
        (el) => el.getBoundingClientRect().bottom > top + 1 && /Paragrafo/.test(el.textContent ?? ""),
      );
      return Number(visibile?.textContent?.match(/\d+/)?.[0]);
    },
    [scroller, righe] as const,
  );

test("scrolling the Sorgente in Affiancato scrolls the Anteprima testo to the same Markdown line", async ({ page }) => {
  await openWithStubHost(page);
  await load(page, "markdown", paragrafi);
  await expect(anteprima(page)).toContainText("Paragrafo 200");

  await page.locator(".cm-scroller").evaluate((el) => (el.scrollTop = el.scrollHeight * 0.6));

  await expect
    .poll(async () => {
      const riga = await primoParagrafoVisibile(page, ".cm-scroller", ".cm-line");
      return Math.abs((await primoParagrafoVisibile(page, ".anteprima-testo", ".anteprima-testo p")) - riga);
    })
    .toBeLessThanOrEqual(2);
});

test("scrolling the Anteprima testo in Affiancato scrolls the Sorgente to the same Markdown line", async ({ page }) => {
  await openWithStubHost(page);
  await load(page, "markdown", paragrafi);
  await expect(anteprima(page)).toContainText("Paragrafo 200");

  await anteprima(page).evaluate((el) => (el.scrollTop = el.scrollHeight * 0.3));

  await expect
    .poll(async () => {
      const riga = await primoParagrafoVisibile(page, ".anteprima-testo", ".anteprima-testo p");
      return Math.abs((await primoParagrafoVisibile(page, ".cm-scroller", ".cm-line")) - riga);
    })
    .toBeLessThanOrEqual(2);
});

// Aspetto

const loadScuro = (page: Page, format: string, content: string) => load(page, format, content, "affiancato", null, "scuro");
const setAspetto = (page: Page, aspetto: string) => page.evaluate((aspetto) => (window as any).hydragram.setAspetto(aspetto), aspetto);
const svgRadice = (page: Page) => anteprima(page).locator("> svg");

test("in scuro Mermaid renders with its dark theme", async ({ page }) => {
  await openWithStubHost(page);
  await loadScuro(page, "mermaid", "graph TD\nAlpha-->Beta");

  // Node fill of Mermaid's dark theme (mainBkg).
  await expect(anteprima(page).locator(".node rect").first()).toHaveCSS("fill", "rgb(31, 32, 32)");
});

test("in scuro a Mermaid theme written in the Sorgente wins", async ({ page }) => {
  await openWithStubHost(page);
  await loadScuro(page, "mermaid", "---\nconfig:\n  theme: forest\n---\ngraph TD\nAlpha-->Beta");

  // Node fill of Mermaid's forest theme.
  await expect(anteprima(page).locator(".node rect").first()).toHaveCSS("fill", "rgb(205, 228, 152)");
});

test("in scuro PlantUML renders with its dark skin", async ({ page }) => {
  await openWithStubHost(page);
  await loadScuro(page, "plantuml", "@startuml\nAlice -> Bob\n@enduml");

  await expect(svgRadice(page)).toContainText("Bob");
  // Lifelines of PlantUML's dark skin are light grey (#181818 in the light one).
  await expect(svgRadice(page).locator(".participant-lifeline line").first()).toHaveAttribute("stroke", "#E7E7E7");
});

test("in scuro a PlantUML !theme switches to its dark mode", async ({ page }) => {
  await openWithStubHost(page);
  const sorgente = "@startuml\n!theme cerulean\nAlice -> Bob\n@enduml";
  await load(page, "plantuml", sorgente);
  await expect(svgRadice(page)).toContainText("Bob");
  const chiaro = await svgRadice(page).innerHTML();

  await setAspetto(page, "scuro");

  await expect.poll(() => svgRadice(page).innerHTML()).not.toBe(chiaro);
});

test("in scuro a PlantUML error still points at the line of the file", async ({ page }) => {
  await openWithStubHost(page);
  await loadScuro(page, "plantuml", "@startuml\nAlice -> Bob\nthis is not plantuml\n@enduml");

  await expect.poll(() => lastRenderState(page)).toMatchObject({ ok: false, line: 3 });
});

test("in scuro D2 renders with Dark Mauve, or with the dark-theme-id of the Sorgente", async ({ page }) => {
  await openWithStubHost(page);
  await loadScuro(page, "d2", "alpha -> beta");
  await expect(svgRadice(page)).toContainText("beta");
  // Dark Mauve (theme 200) background.
  expect(await svgRadice(page).innerHTML()).toContain(`fill="#1E1E2E"`);
  expect(await svgRadice(page).innerHTML()).not.toContain("prefers-color-scheme");

  await loadScuro(page, "d2", "vars: {\n  d2-config: {\n    dark-theme-id: 201\n  }\n}\nalpha -> gamma");
  await expect(svgRadice(page)).toContainText("gamma");
  // Dark Flagship Terrastruct (theme 201) background.
  expect(await svgRadice(page).innerHTML()).toContain(`fill="#000410"`);
});

test("in scuro DOT is inverted by a CSS filter", async ({ page }) => {
  await openWithStubHost(page);
  await loadScuro(page, "dot", "digraph { alpha -> beta }");

  await expect(svgRadice(page)).toHaveCSS("filter", "invert(0.93) hue-rotate(180deg)");
});

test("changing Aspetto redraws the Anteprima without touching the Sorgente", async ({ page }) => {
  await openWithStubHost(page);
  await load(page, "dot", "digraph { alpha -> beta }");
  await expect(svgRadice(page)).toHaveCSS("filter", "none");

  await setAspetto(page, "scuro");

  await expect(svgRadice(page)).toHaveCSS("filter", "invert(0.93) hue-rotate(180deg)");
  await expect(sorgente(page)).toHaveText("digraph { alpha -> beta }");
  expect((await sentToHost(page)).filter((m: { type: string }) => m.type === "contentChanged")).toEqual([]);
});

const setRenderOption = (page: Page, id: string, value: string | boolean) =>
  page.evaluate(([id, value]) => (window as any).hydragram.setRenderOption({ id, value }), [id, value] as const);

const lastContent = async (page: Page) =>
  ((await sentToHost(page)) as any[]).filter((m) => m.type === "contentChanged").at(-1)?.content;

test("setting the Mermaid direction changes the flowchart header in place and reports the modified content", async ({ page }) => {
  await openWithStubHost(page);
  await load(page, "mermaid", "flowchart TD\n  A --> B");

  await setRenderOption(page, "direzione", "LR");

  await expect.poll(() => lastContent(page)).toBe("flowchart LR\n  A --> B");
});

const lastRenderOptions = async (page: Page) =>
  ((await sentToHost(page)) as any[]).filter((m) => m.type === "renderOptions").at(-1);

test("a loaded Mermaid Documento reports its Opzioni di render, defaults included", async ({ page }) => {
  await openWithStubHost(page);
  await load(page, "mermaid", "flowchart LR\n  A --> B");

  await expect.poll(() => lastRenderOptions(page)).toEqual({
    type: "renderOptions",
    values: { direzione: "LR", tema: "default", aspettoAMano: false, motoreDiLayout: "elk" },
    disabled: {},
  });
});

test("the Mermaid direction is written even when the flowchart header has none, keeping the graph keyword", async ({ page }) => {
  await openWithStubHost(page);
  await load(page, "mermaid", "graph\n  A --> B");

  await setRenderOption(page, "direzione", "TD");

  await expect.poll(() => lastContent(page)).toBe("graph TD\n  A --> B");
  expect((await lastRenderOptions(page)).values.direzione).toBe("TD");
});

test("the Mermaid direction cannot be set on a diagram that is not a flowchart", async ({ page }) => {
  await openWithStubHost(page);
  await load(page, "mermaid", "sequenceDiagram\n  A->>B: ciao");

  await expect.poll(() => lastRenderOptions(page)).toMatchObject({ disabled: { direzione: "Solo per i flowchart" } });
  await setRenderOption(page, "direzione", "LR");
  expect(await lastContent(page)).toBeUndefined();
});

test("setting a Mermaid theme creates the config: frontmatter at the top, changing it edits the line, resetting it removes line and container", async ({ page }) => {
  await openWithStubHost(page);
  await load(page, "mermaid", "flowchart TD\n  A --> B");

  await setRenderOption(page, "tema", "forest");
  await expect.poll(() => lastContent(page)).toBe("---\nconfig:\n  theme: forest\n---\nflowchart TD\n  A --> B");

  await setRenderOption(page, "tema", "neo-dark");
  await expect.poll(() => lastContent(page)).toBe("---\nconfig:\n  theme: neo-dark\n---\nflowchart TD\n  A --> B");
  expect((await lastRenderOptions(page)).values.tema).toBe("neo-dark");

  await setRenderOption(page, "tema", "default");
  await expect.poll(() => lastContent(page)).toBe("flowchart TD\n  A --> B");
});

test("Mermaid aspetto a mano and motore di layout go into the existing config: and leave the rest of the frontmatter alone", async ({ page }) => {
  await openWithStubHost(page);
  await load(page, "mermaid", "---\ntitle: Ordini\nconfig:\n    theme: dark\n---\nflowchart TD\n  A --> B");

  await setRenderOption(page, "aspettoAMano", true);
  await expect.poll(() => lastContent(page)).toBe(
    "---\ntitle: Ordini\nconfig:\n    look: handDrawn\n    theme: dark\n---\nflowchart TD\n  A --> B",
  );
  await setRenderOption(page, "motoreDiLayout", "dagre");
  await expect.poll(() => lastContent(page)).toBe(
    "---\ntitle: Ordini\nconfig:\n    layout: dagre\n    look: handDrawn\n    theme: dark\n---\nflowchart TD\n  A --> B",
  );
  expect((await lastRenderOptions(page)).values).toEqual({ direzione: "TD", tema: "dark", aspettoAMano: true, motoreDiLayout: "dagre" });

  await setRenderOption(page, "aspettoAMano", false);
  await setRenderOption(page, "motoreDiLayout", "elk");
  await setRenderOption(page, "tema", "default");
  await expect.poll(() => lastContent(page)).toBe("---\ntitle: Ordini\n---\nflowchart TD\n  A --> B");
});

test("a Mermaid option already in %%{init}%% is shown and changed in place there, and removed with the directive when reset", async ({ page }) => {
  await openWithStubHost(page);
  await load(page, "mermaid", "---\nconfig:\n  theme: forest\n---\n%%{init: {'theme': 'dark', 'look': 'handDrawn'}}%%\nflowchart TD\n  A --> B");
  await expect.poll(() => lastRenderOptions(page)).toMatchObject({ values: { tema: "dark", aspettoAMano: true } });

  await setRenderOption(page, "tema", "neutral");
  await expect.poll(() => lastContent(page)).toBe(
    "---\nconfig:\n  theme: forest\n---\n%%{init: {'theme': 'neutral', 'look': 'handDrawn'}}%%\nflowchart TD\n  A --> B",
  );
  await setRenderOption(page, "tema", "default");
  await setRenderOption(page, "aspettoAMano", false);
  await expect.poll(() => lastContent(page)).toBe("---\nconfig:\n  theme: forest\n---\nflowchart TD\n  A --> B");
});

test("a Mermaid option in a %%{init}%% that cannot be parsed cannot be changed", async ({ page }) => {
  await openWithStubHost(page);
  await load(page, "mermaid", "%%{init: {theme: 'dark'}}%%\nflowchart TD\n  A --> B");

  await expect.poll(() => lastRenderOptions(page)).toMatchObject({ disabled: { tema: "impostato da %%{init}%%" } });
  await setRenderOption(page, "tema", "forest");
  expect(await lastContent(page)).toBeUndefined();
});

test("a change of Opzione di render highlights the written line and Cmd+Z undoes it", async ({ page }) => {
  await openWithStubHost(page);
  await load(page, "mermaid", "flowchart TD\n  A --> B");

  await setRenderOption(page, "motoreDiLayout", "dagre");
  await expect(righeCambiate(page)).toHaveText(["  layout: dagre"]);

  await sorgente(page).click();
  await page.keyboard.press("Meta+z");
  await expect.poll(() => lastContent(page)).toBe("flowchart TD\n  A --> B");
});

test("a Mermaid Sorgente with the Opzioni di render written renders without error", async ({ page }) => {
  await openWithStubHost(page);
  await load(page, "mermaid", "flowchart TD\n  Alpha --> Beta");

  for (const [id, value] of [["tema", "forest"], ["aspettoAMano", true], ["motoreDiLayout", "dagre"], ["direzione", "LR"]] as const) {
    await setRenderOption(page, id, value);
  }

  await expect.poll(async () => ((await sentToHost(page)) as any[]).filter((m) => m.type === "renderState").at(-1)).toEqual({ type: "renderState", ok: true });
  await expect(anteprima(page).locator("svg")).toContainText("Beta");
});

const mappa = (page: Page) => page.getByTestId("mappa");
const loadMappa = (page: Page, content: string, aspetto = "chiaro") =>
  load(page, "markdown", content, "affiancato", null, aspetto, { vista: "Mappa" });

test("the Mappa of a Markdown Documento shows its headings and follows a Ricarica", async ({ page }) => {
  await openWithStubHost(page);
  await loadMappa(page, "# Shop\n\n## Flusso\n\n- Carrello\n\n## Deploy\n");

  await expect(mappa(page)).toContainText("Shop");
  await expect(mappa(page)).toContainText("Flusso");
  await expect(mappa(page)).toContainText("Deploy");
  await expect(anteprima(page)).toBeHidden();

  await reload(page, "# Shop\n\n## Flusso\n\n## Monitoraggio\n", [5]);

  await expect(mappa(page)).toContainText("Monitoraggio");
  await expect(mappa(page)).not.toContainText("Deploy");
});

test("setting the Mappa expansion creates the markmap: frontmatter, changing it edits the line, resetting it removes line and container", async ({ page }) => {
  await openWithStubHost(page);
  await load(page, "markdown", "# Shop\n\n## Flusso");
  await expect.poll(() => lastRenderOptions(page)).toEqual({
    type: "renderOptions",
    values: { espansioneMappa: "tutto", vista: "Anteprima testo", temaMarkdown: "Sistema" },
    disabled: {},
  });

  await setRenderOption(page, "espansioneMappa", "2");
  await expect.poll(() => lastContent(page)).toBe("---\nmarkmap:\n  initialExpandLevel: 2\n---\n# Shop\n\n## Flusso");
  await expect(righeCambiate(page)).toHaveText(["  initialExpandLevel: 2"]);

  await setRenderOption(page, "espansioneMappa", "1");
  await expect.poll(() => lastContent(page)).toBe("---\nmarkmap:\n  initialExpandLevel: 1\n---\n# Shop\n\n## Flusso");
  expect((await lastRenderOptions(page)).values.espansioneMappa).toBe("1");

  await setRenderOption(page, "espansioneMappa", "tutto");
  await expect.poll(() => lastContent(page)).toBe("# Shop\n\n## Flusso");
});

test("the Mappa expansion goes into an existing frontmatter and leaves the rest of it alone", async ({ page }) => {
  await openWithStubHost(page);
  await load(page, "markdown", "---\ntitle: Shop\nmarkmap:\n    colorFreezeLevel: 2\n---\n# Shop");

  await setRenderOption(page, "espansioneMappa", "3");
  await expect.poll(() => lastContent(page)).toBe("---\ntitle: Shop\nmarkmap:\n    initialExpandLevel: 3\n    colorFreezeLevel: 2\n---\n# Shop");

  await setRenderOption(page, "espansioneMappa", "tutto");
  await expect.poll(() => lastContent(page)).toBe("---\ntitle: Shop\nmarkmap:\n    colorFreezeLevel: 2\n---\n# Shop");
});

test("the Mappa opens expanded to the level written in the markmap: frontmatter", async ({ page }) => {
  await openWithStubHost(page);
  await loadMappa(page, "---\nmarkmap:\n  initialExpandLevel: 2\n---\n# Shop\n\n## Flusso\n\n### Carrello");

  await expect(mappa(page)).toContainText("Flusso");
  await expect(mappa(page)).not.toContainText("Carrello");

  await setRenderOption(page, "espansioneMappa", "tutto");
  await expect(mappa(page)).toContainText("Carrello");
});

const anteprimaTesto = (page: Page) => page.locator(".anteprima-testo");

test("Anteprima testo/Mappa and the Markdown theme change only the Anteprima: never a contentChanged", async ({ page }) => {
  await openWithStubHost(page);
  await load(page, "markdown", "# Shop\n\n```js\nconst x = 1;\n```");

  await setRenderOption(page, "vista", "Mappa");
  await expect(mappa(page)).toContainText("Shop");
  await expect(anteprimaTesto(page)).toBeHidden();
  await setRenderOption(page, "temaMarkdown", "GitHub");
  await setRenderOption(page, "vista", "Anteprima testo");
  await expect(anteprimaTesto(page)).toBeVisible();
  await expect(mappa(page)).toBeHidden();

  await expect.poll(() => lastRenderOptions(page)).toMatchObject({ values: { vista: "Anteprima testo", temaMarkdown: "GitHub" } });
  expect((await sentToHost(page)).filter((m: { type: string }) => m.type === "contentChanged")).toEqual([]);
  // GitHub: github-markdown-css and the matching highlight.js theme.
  await expect(anteprimaTesto(page)).toHaveCSS("background-color", "rgb(255, 255, 255)");
  await expect(anteprimaTesto(page).locator(".hljs-keyword")).toHaveCSS("color", "rgb(215, 58, 73)");
});

test("a Markdown Documento opens with the Solo Anteprima settings the host remembers", async ({ page }) => {
  await openWithStubHost(page);
  await load(page, "markdown", "# Shop", "affiancato", null, "chiaro", { temaMarkdown: "Serif" });

  await expect(anteprimaTesto(page)).toContainText("Shop");
  await expect(anteprimaTesto(page)).toHaveCSS("font-family", /Georgia/);
  await expect.poll(() => lastRenderOptions(page)).toMatchObject({ values: { vista: "Anteprima testo", temaMarkdown: "Serif" } });
});

for (const [tema, sfondo, keyword] of [
  ["Sistema", "rgb(40, 44, 52)", "rgb(255, 255, 255)"],
  ["GitHub", "rgb(13, 17, 23)", "rgb(255, 123, 114)"],
  ["Serif", "rgb(31, 28, 24)", "rgb(255, 255, 255)"],
] as const) {
  test(`in scuro the ${tema} Markdown theme has its dark variant and matching highlight.js theme`, async ({ page }) => {
    await openWithStubHost(page);
    await load(page, "markdown", "# Shop\n\n```js\nconst x = 1;\n```", "affiancato", null, "chiaro", { temaMarkdown: tema });
    await expect(anteprimaTesto(page)).toContainText("Shop");

    await setAspetto(page, "scuro");

    await expect(anteprimaTesto(page)).toHaveCSS("background-color", sfondo);
    await expect(anteprimaTesto(page).locator(".hljs-keyword")).toHaveCSS("color", keyword);
    expect((await sentToHost(page)).filter((m: { type: string }) => m.type === "contentChanged")).toEqual([]);
  });
}

test("in scuro the Mappa uses its dark variant", async ({ page }) => {
  await openWithStubHost(page);
  await loadMappa(page, "# Shop\n\n## Flusso", "scuro");

  await expect(mappa(page)).toContainText("Flusso");
  await expect(mappa(page)).toHaveClass(/markmap-dark/);
  await setAspetto(page, "chiaro");
  await expect(mappa(page)).not.toHaveClass(/markmap-dark/);
});

test("in scuro the diagram blocks of a Markdown Sorgente follow the dark rule of their Formato", async ({ page }) => {
  await openWithStubHost(page);
  await load(page, "markdown", "```dot\ndigraph { a -> b }\n```", "affiancato", null, "scuro");

  await expect(anteprimaTesto(page).locator(".diagramma > svg")).toHaveCSS("filter", "invert(0.93) hue-rotate(180deg)");
});

test("a Ricarica keeps the zoom and pan of the Mappa", async ({ page }) => {
  await openWithStubHost(page);
  await loadMappa(page, "# Shop\n\n## Flusso");
  await expect(mappa(page)).toContainText("Flusso");
  const box = (await mappa(page).boundingBox())!;
  await page.mouse.move(box.x + box.width / 2, box.y + box.height / 2);
  await page.mouse.wheel(0, -300);
  const transform = () => mappa(page).locator("svg > g").first().getAttribute("transform");
  await expect.poll(transform).not.toBeNull();
  const zoomed = await transform();

  await reload(page, "# Shop\n\n## Flusso\n\n## Deploy", [5]);

  await expect(mappa(page)).toContainText("Deploy");
  expect(await transform()).toBe(zoomed);
});
