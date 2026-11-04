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
  await load(page, "dot", null);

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
  const scroller = page.locator(".cm-scroller");
  const reloaded = ["graph TD", ...lines.slice(0, 150), "Changed-->Line", ...lines.slice(151)].join("\n");

  // Home, scroll and Ricarica in the same frame: the cursor's pending scrollIntoView must not win over the scroll position.
  await scroller.evaluate((el, reloaded) => {
    el.querySelector(".cm-content")!.dispatchEvent(new KeyboardEvent("keydown", { key: "Home", bubbles: true, cancelable: true }));
    el.scrollTop = 1500;
    (window as any).hydragram.reload({ content: reloaded, changedLines: [152] });
  }, reloaded);
  await page.evaluate(() => new Promise((r) => requestAnimationFrame(() => requestAnimationFrame(r))));

  expect(await scroller.evaluate((el) => el.scrollTop)).toBe(1500);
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
    const bytes = readFileSync(new URL(`../../Resources/templates/${file}`, import.meta.url));
    // The host passes the Sorgente, or for Excalidraw the file's bytes in base64.
    const content = format === "excalidraw" ? bytes.toString("base64") : bytes.toString("utf8");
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
    '![logo](img/logo%20uno.png)\n\n<img src="../altro.svg" alt="html">\n\n![remoto](https://example.com/x.png)\n\n' +
      '<img src="data:image/gif;base64,R0lGODlhAQABAAAAACw=" srcset="https://example.com/srcset.png 2x" alt="srcset">\n\n' +
      '<div style="background: url(https://example.com/style.gif); height: 10px">sfondo</div>',

    "affiancato",
    "file:///tmp/docs/",
  );

  const testo = anteprima(page);
  await expect(testo.getByRole("img", { name: "logo" })).toHaveAttribute("src", "app://file/tmp/docs/img/logo%20uno.png");
  await expect(testo.getByRole("img", { name: "html" })).toHaveAttribute("src", "app://file/tmp/altro.svg");
  await expect(testo.getByRole("img", { name: "remoto" })).toHaveCount(0);
  await expect(testo).toContainText("remoto");
  await expect(testo).toContainText("sfondo");
  await page.waitForTimeout(500);
  expect(richieste.filter((url) => url.includes("example.com"))).toEqual([]);
});

test("after the first save the relative images of a new Markdown Documento load from its folder", async ({ page }) => {
  await openWithStubHost(page);
  await load(page, "markdown", "![logo](img/logo.png)\n\nTesto");
  await expect(anteprima(page)).toContainText("Testo");

  await page.evaluate(() => (window as any).hydragram.setFolder("file:///tmp/docs/"));

  await expect(anteprima(page).getByRole("img", { name: "logo" })).toHaveAttribute("src", "app://file/tmp/docs/img/logo.png");
  expect(await sentToHost(page)).not.toContainEqual(expect.objectContaining({ type: "contentChanged" }));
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

test("a change of Opzione di render keeps the cursor and the scroll position of the Sorgente", async ({ page }) => {
  await openWithStubHost(page);
  const righe = Array.from({ length: 300 }, (_, i) => `Riga ${i}`);
  await load(page, "markdown", ["# Shop", ...righe].join("\n"), "sorgente");
  const scroller = page.locator(".cm-scroller");
  await scroller.evaluate((el) => (el.scrollTop = (el.scrollHeight * 250) / 301 - 100));
  await page.getByText("Riga 250", { exact: true }).click();
  await page.keyboard.press("End");
  const scrollTop = await scroller.evaluate((el) => el.scrollTop);

  await setRenderOption(page, "espansioneMappa", "2");
  await expect.poll(() => lastContent(page)).toContain("initialExpandLevel: 2");
  await page.evaluate(() => new Promise((r) => requestAnimationFrame(() => requestAnimationFrame(r))));

  expect(Math.abs((await scroller.evaluate((el) => el.scrollTop)) - scrollTop)).toBeLessThan(100);
  await page.keyboard.type("X");
  await expect.poll(() => lastContent(page)).toContain("Riga 250X\n");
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

// Export: the page renders the current Sorgente again and resolves with the bytes, base64-encoded.
type ExportArgs = { tipo: "png" | "svg"; scala?: number; sfondoTrasparente?: boolean; aspetto?: "chiaro" | "scuro" };
const exportImage = (page: Page, { tipo, scala = 1, sfondoTrasparente = false, aspetto = "chiaro" }: ExportArgs) =>
  page.evaluate((args) => (window as any).hydragram.export(args), { tipo, scala, sfondoTrasparente, aspetto }) as Promise<
    { data: string } | { error: { line: number; message: string } }
  >;

const exportedSvg = async (page: Page, args: Omit<ExportArgs, "tipo"> = {}) => {
  const result = await exportImage(page, { tipo: "svg", ...args });
  if (!("data" in result)) throw new Error(`export rifiutato: ${JSON.stringify(result)}`);
  return Buffer.from(result.data, "base64").toString("utf8");
};

test("an SVG export is a standalone SVG document of the whole diagram", async ({ page }) => {
  await openWithStubHost(page);
  await load(page, "dot", "digraph {\n  Alfa -> Beta\n  Beta -> Gamma\n}");
  await expect(anteprima(page).locator("svg")).toContainText("Gamma");

  const svg = await exportedSvg(page);

  const parsed = await page.evaluate((svg) => {
    const doc = new DOMParser().parseFromString(svg, "image/svg+xml");
    const root = doc.documentElement;
    return { name: root.localName, ns: root.namespaceURI, error: !!doc.querySelector("parsererror"), text: root.textContent };
  }, svg);
  expect(parsed).toMatchObject({ name: "svg", ns: "http://www.w3.org/2000/svg", error: false });
  expect(parsed.text).toContain("Alfa");
  expect(parsed.text).toContain("Gamma");
});

test("an export covers the whole diagram with a fixed margin, whatever the zoom and pan of the Anteprima", async ({ page }) => {
  await openWithStubHost(page);
  await load(page, "mermaid", "graph TD\nAlpha-->Beta\nBeta-->Gamma");
  const svg = anteprima(page).locator("svg");
  await expect(svg).toContainText("Gamma");
  const viewBox = await svg.evaluate((el) => {
    const { width, height } = (el as SVGSVGElement).viewBox.baseVal;
    return { width, height };
  });
  const before = await exportedSvg(page);

  const box = (await svg.boundingBox())!;
  await page.mouse.move(box.x + box.width / 2, box.y + box.height / 2);
  await page.keyboard.down("Meta");
  await page.mouse.wheel(0, -400);
  await page.keyboard.up("Meta");
  await page.mouse.down();
  await page.mouse.move(box.x + 300, box.y + 200, { steps: 5 });
  await page.mouse.up();
  await expect.poll(async () => (await svg.boundingBox())!.width).toBeGreaterThan(box.width * 1.2);
  const after = await exportedSvg(page);

  const size = (svg: string) =>
    page.evaluate((svg) => {
      const root = new DOMParser().parseFromString(svg, "image/svg+xml").documentElement as unknown as SVGSVGElement;
      return { width: root.getAttribute("width"), height: root.getAttribute("height"), style: root.getAttribute("style") ?? "" };
    }, svg);
  expect(await size(after)).toEqual(await size(before));
  expect(await size(before)).toMatchObject({ width: String(viewBox.width + 32), height: String(viewBox.height + 32) });
  expect((await size(after)).style).not.toContain("scale");
});

const exportedPng = async (page: Page, args: Omit<ExportArgs, "tipo"> = {}) => {
  const result = await exportImage(page, { tipo: "png", ...args });
  if (!("data" in result)) throw new Error(`export rifiutato: ${JSON.stringify(result)}`);
  return result.data;
};

/** Decodes a base64 PNG in the page: its size and the RGBA of the pixel at (x, y). */
const pngPixel = (page: Page, png: string, x = 0, y = 0) =>
  page.evaluate(
    async ([png, x, y]) => {
      const image = new Image();
      image.src = `data:image/png;base64,${png}`;
      await image.decode();
      const canvas = document.createElement("canvas");
      canvas.width = image.naturalWidth;
      canvas.height = image.naturalHeight;
      const context = canvas.getContext("2d")!;
      context.drawImage(image, 0, 0);
      return { width: image.naturalWidth, height: image.naturalHeight, rgba: [...context.getImageData(x, y, 1, 1).data] };
    },
    [png, x, y] as const,
  );

test("a PNG export is a PNG of the whole diagram at the chosen scale", async ({ page }) => {
  await openWithStubHost(page);
  await load(page, "dot", "digraph {\n  Alfa -> Beta\n}");
  await expect(anteprima(page).locator("svg")).toContainText("Beta");
  const svg = await page.evaluate(async (svg) => {
    const root = new DOMParser().parseFromString(svg, "image/svg+xml").documentElement;
    return { width: Number(root.getAttribute("width")), height: Number(root.getAttribute("height")) };
  }, await exportedSvg(page));

  const uno = await exportedPng(page, { scala: 1 });
  const tre = await exportedPng(page, { scala: 3 });

  expect(Buffer.from(uno, "base64").subarray(0, 8)).toEqual(Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]));
  expect(await pngPixel(page, uno)).toMatchObject({ width: Math.round(svg.width), height: Math.round(svg.height) });
  expect(await pngPixel(page, tre)).toMatchObject({ width: Math.round(svg.width * 3), height: Math.round(svg.height * 3) });
});

for (const [format, content] of [
  ["dot", "digraph {\n  Alfa -> Beta\n}"],
  ["mermaid", "graph TD\nAlfa-->Beta"],
] as const) {
  test(`a ${format} PNG export has the Anteprima background, or none with sfondo trasparente`, async ({ page }) => {
    await openWithStubHost(page);
    await load(page, format, content);
    await expect(anteprima(page).locator("svg")).toContainText("Beta");

    const opaco = await exportedPng(page, { sfondoTrasparente: false });
    const trasparente = await exportedPng(page, { sfondoTrasparente: true });

    // (0, 0) is in the margin, (18, 18) just inside the diagram's own area.
    expect((await pngPixel(page, opaco, 0, 0)).rgba).toEqual([255, 255, 255, 255]);
    expect((await pngPixel(page, opaco, 18, 18)).rgba).toEqual([255, 255, 255, 255]);
    expect((await pngPixel(page, trasparente, 0, 0)).rgba[3]).toBe(0);
    expect((await pngPixel(page, trasparente, 18, 18)).rgba[3]).toBe(0);
  });
}

test("an export uses the chosen Aspetto, whatever the Aspetto of the Anteprima", async ({ page }) => {
  await openWithStubHost(page);
  await load(page, "mermaid", "graph TD\nAlfa-->Beta", "affiancato", null, "scuro");
  await expect(anteprima(page).locator("svg")).toContainText("Beta");

  expect((await pngPixel(page, await exportedPng(page, { aspetto: "chiaro" }))).rgba).toEqual([255, 255, 255, 255]);
  expect((await pngPixel(page, await exportedPng(page, { aspetto: "scuro" }))).rgba).toEqual([0x28, 0x2c, 0x34, 255]);
  expect(await exportedSvg(page, { aspetto: "scuro" })).toContain("fill:#ccc");
});

test("a dark Graphviz DOT export has the dark colours written in the SVG, without a CSS filter", async ({ page }) => {
  await openWithStubHost(page);
  await load(page, "dot", "digraph {\n  Alfa -> Beta\n}");
  await expect(anteprima(page).locator("svg")).toContainText("Beta");

  const svg = await exportedSvg(page, { aspetto: "scuro" });
  const png = await exportedPng(page, { aspetto: "scuro" });

  expect(svg).not.toContain("filter");
  // White inverted at 93% is rgb(18, 18, 18); black becomes rgb(237, 237, 237).
  expect(svg).toContain('fill="#121212"');
  expect(svg).toContain('stroke="#ededed"');
  const { rgba } = await pngPixel(page, png, 0, 0);
  expect(rgba).toEqual([18, 18, 18, 255]);
});

test("an export is rejected with the error line while the Anteprima has an error", async ({ page }) => {
  await openWithStubHost(page);
  await load(page, "dot", "digraph {\n  Alfa -> Beta\n  Beta -> Gamma\n}");
  await expect(anteprima(page).locator("svg")).toContainText("Gamma");

  await sorgente(page).getByText("Alfa -> Beta").click();
  await page.keyboard.press("End");
  await page.keyboard.type(" [color=");
  await expect(anteprima(page)).toHaveAttribute("data-state", "error");

  expect(await exportImage(page, { tipo: "svg" })).toMatchObject({ error: { line: 2 } });
  expect(await exportImage(page, { tipo: "png", scala: 2 })).toMatchObject({ error: { line: 2 } });
});

for (const [format, content] of [
  ["plantuml", "@startuml\nAlfa -> Beta\n@enduml"],
  ["d2", "Alfa -> Beta"],
] as const) {
  test(`a ${format} diagram exports as SVG and PNG`, async ({ page }) => {
    await openWithStubHost(page);
    await load(page, format, content);
    await expect(anteprima(page).locator("> svg")).toContainText("Beta", { timeout: 15_000 });

    const svg = await exportedSvg(page);
    const png = await pngPixel(page, await exportedPng(page, { scala: 2 }));

    const width = await page.evaluate((svg) => Number(new DOMParser().parseFromString(svg, "image/svg+xml").documentElement.getAttribute("width")), svg);
    expect(svg).toContain("Beta");
    expect(png.width).toBe(Math.round(width * 2));
    expect(png.rgba).toEqual([255, 255, 255, 255]);
  });
}
test("a loaded PlantUML Documento reports its Opzioni di render, defaults included", async ({ page }) => {
  await openWithStubHost(page);
  await load(page, "plantuml", "@startuml\nA -> B\n@enduml");

  await expect.poll(() => lastRenderOptions(page)).toEqual({
    type: "renderOptions",
    values: { direzione: "top to bottom", tema: "_none_", aspettoAMano: false },
    disabled: {},
  });
});

test("setting the PlantUML direction inserts it after @startuml, changing it edits the line, and top to bottom stays written", async ({ page }) => {
  await openWithStubHost(page);
  await load(page, "plantuml", "@startuml\nclass A\nA --> B\n@enduml");

  await setRenderOption(page, "direzione", "left to right");
  await expect.poll(() => lastContent(page)).toBe("@startuml\nleft to right direction\nclass A\nA --> B\n@enduml");
  expect((await lastRenderOptions(page)).values.direzione).toBe("left to right");

  await setRenderOption(page, "direzione", "top to bottom");
  await expect.poll(() => lastContent(page)).toBe("@startuml\ntop to bottom direction\nclass A\nA --> B\n@enduml");
});

test("the PlantUML theme is read from the last !theme, changed there, and resetting it removes every !theme line", async ({ page }) => {
  await openWithStubHost(page);
  await load(page, "plantuml", "@startuml\n!theme amiga\nA -> B\n!theme mars\n@enduml");
  await expect.poll(() => lastRenderOptions(page)).toMatchObject({ values: { tema: "mars" } });

  await setRenderOption(page, "tema", "sketchy");
  await expect.poll(() => lastContent(page)).toBe("@startuml\n!theme amiga\nA -> B\n!theme sketchy\n@enduml");

  await setRenderOption(page, "tema", "_none_");
  await expect.poll(() => lastContent(page)).toBe("@startuml\nA -> B\n@enduml");
});

test("PlantUML aspetto a mano writes skinparam handwritten after @startuml and turning it off removes it", async ({ page }) => {
  await openWithStubHost(page);
  await load(page, "plantuml", "@startuml\n!theme mars\nA -> B\n@enduml");

  await setRenderOption(page, "aspettoAMano", true);
  await expect.poll(() => lastContent(page)).toBe("@startuml\nskinparam handwritten true\n!theme mars\nA -> B\n@enduml");
  expect((await lastRenderOptions(page)).values.aspettoAMano).toBe(true);

  await setRenderOption(page, "aspettoAMano", false);
  await expect.poll(() => lastContent(page)).toBe("@startuml\n!theme mars\nA -> B\n@enduml");
});

test("a PlantUML Sorgente with the Opzioni di render written renders without error", async ({ page }) => {
  await openWithStubHost(page);
  await load(page, "plantuml", "@startuml\nclass Alpha\nAlpha --> Beta\n@enduml");

  for (const [id, value] of [["tema", "sketchy"], ["aspettoAMano", true], ["direzione", "left to right"]] as const) {
    await setRenderOption(page, id, value);
  }

  await expect.poll(() => lastContent(page)).toBe(
    "@startuml\nleft to right direction\nskinparam handwritten true\n!theme sketchy\nclass Alpha\nAlpha --> Beta\n@enduml",
  );
  await expect.poll(() => lastRenderState(page)).toEqual({ type: "renderState", ok: true });
  await expect(anteprima(page).locator("svg")).toContainText("Beta");
});

test("a loaded DOT Documento reports its Opzioni di render, defaults included", async ({ page }) => {
  await openWithStubHost(page);
  await load(page, "dot", "digraph {\n  a -> b\n}");

  await expect.poll(() => lastRenderOptions(page)).toEqual({
    type: "renderOptions",
    values: { direzione: "TB", motoreDiLayout: "dot" },
    disabled: {},
  });
});

test("setting the DOT rankdir inserts it after digraph {, with the statements' indentation, and changing it keeps the written style", async ({ page }) => {
  await openWithStubHost(page);
  await load(page, "dot", "digraph G {\n    a -> b\n}");

  await setRenderOption(page, "direzione", "LR");
  await expect.poll(() => lastContent(page)).toBe("digraph G {\n    rankdir=LR\n    a -> b\n}");

  await load(page, "dot", 'digraph G {\n  rankdir = "BT";\n  subgraph s { rankdir=LR }\n  a -> b\n}');
  await expect.poll(() => lastRenderOptions(page)).toMatchObject({ values: { direzione: "BT" } });
  await setRenderOption(page, "direzione", "RL");
  await expect.poll(() => lastContent(page)).toBe('digraph G {\n  rankdir = "RL";\n  subgraph s { rankdir=LR }\n  a -> b\n}');
  await setRenderOption(page, "direzione", "TB");
  await expect.poll(() => lastContent(page)).toBe('digraph G {\n  rankdir = "TB";\n  subgraph s { rankdir=LR }\n  a -> b\n}');
});

test("DOT comments are neither read nor changed as Opzioni di render", async ({ page }) => {
  await openWithStubHost(page);
  const commentato = "digraph G {\n  // rankdir=LR era troppo largo\n  /* { layout=neato */\n# rankdir=BT\n  a -> b\n}";
  await load(page, "dot", commentato);
  await expect.poll(() => lastRenderOptions(page)).toMatchObject({ values: { direzione: "TB", motoreDiLayout: "dot" } });

  await setRenderOption(page, "direzione", "RL");
  await expect.poll(() => lastContent(page)).toBe(commentato.replace("digraph G {\n", "digraph G {\n  rankdir=RL\n"));
});

test("the DOT layout is inserted at the top, and resetting it to dot removes the line", async ({ page }) => {
  await openWithStubHost(page);
  await load(page, "dot", "digraph {\n  a -> b\n}");

  await setRenderOption(page, "motoreDiLayout", "neato");
  await expect.poll(() => lastContent(page)).toBe("digraph {\n  layout=neato\n  a -> b\n}");
  await setRenderOption(page, "motoreDiLayout", "circo");
  await expect.poll(() => lastContent(page)).toBe("digraph {\n  layout=circo\n  a -> b\n}");
  await setRenderOption(page, "motoreDiLayout", "dot");
  await expect.poll(() => lastContent(page)).toBe("digraph {\n  a -> b\n}");
});

test("DOT attributes inside graph [ ] are changed there, and resetting the last one removes the empty graph []", async ({ page }) => {
  await openWithStubHost(page);
  await load(page, "dot", "digraph {\n  graph [rankdir=LR, layout=fdp];\n  a -> b\n}");
  await expect.poll(() => lastRenderOptions(page)).toMatchObject({ values: { direzione: "LR", motoreDiLayout: "fdp" } });

  await setRenderOption(page, "direzione", "BT");
  await expect.poll(() => lastContent(page)).toBe("digraph {\n  graph [rankdir=BT, layout=fdp];\n  a -> b\n}");
  await setRenderOption(page, "motoreDiLayout", "dot");
  await expect.poll(() => lastContent(page)).toBe("digraph {\n  graph [rankdir=BT];\n  a -> b\n}");

  await load(page, "dot", "digraph {\n  graph [layout=twopi]\n  a -> b\n}");
  await setRenderOption(page, "motoreDiLayout", "dot");
  await expect.poll(() => lastContent(page)).toBe("digraph {\n  a -> b\n}");
});

test("a DOT graph written on one line is split after { to insert the attribute", async ({ page }) => {
  await openWithStubHost(page);
  await load(page, "dot", "digraph { a -> b }");

  await setRenderOption(page, "direzione", "LR");
  await expect.poll(() => lastContent(page)).toBe("digraph {\n  rankdir=LR\n  a -> b }");
});

test("a DOT Sorgente with the Opzioni di render written renders without error", async ({ page }) => {
  await openWithStubHost(page);
  await load(page, "dot", "digraph {\n  Alpha -> Beta\n}");

  await setRenderOption(page, "direzione", "LR");
  await setRenderOption(page, "motoreDiLayout", "neato");

  await expect.poll(() => lastContent(page)).toBe("digraph {\n  layout=neato\n  rankdir=LR\n  Alpha -> Beta\n}");
  await expect.poll(() => lastRenderState(page)).toEqual({ type: "renderState", ok: true });
  await expect(anteprima(page).locator("svg")).toContainText("Beta");
});

test("a loaded D2 Documento reports its Opzioni di render, defaults included", async ({ page }) => {
  await openWithStubHost(page);
  await load(page, "d2", "a -> b");

  await expect.poll(() => lastRenderOptions(page)).toEqual({
    type: "renderOptions",
    values: { direzione: "down", motoreDiLayout: "dagre", tema: "Neutral Default", aspettoAMano: false },
    disabled: {},
  });
});

test("setting the D2 direction inserts direction: at the top, changes it in place, and down stays written", async ({ page }) => {
  await openWithStubHost(page);
  await load(page, "d2", "x: {\n  direction: left\n  a -> b\n}");

  await setRenderOption(page, "direzione", "right");
  await expect.poll(() => lastContent(page)).toBe("direction: right\nx: {\n  direction: left\n  a -> b\n}");
  await setRenderOption(page, "direzione", "down");
  await expect.poll(() => lastContent(page)).toBe("direction: down\nx: {\n  direction: left\n  a -> b\n}");
  expect((await lastRenderOptions(page)).values.direzione).toBe("down");
});

test("D2 aspetto a mano and motore di layout create vars.d2-config at the top, and resetting them removes the containers", async ({ page }) => {
  await openWithStubHost(page);
  await load(page, "d2", "a -> b");

  await setRenderOption(page, "aspettoAMano", true);
  await expect.poll(() => lastContent(page)).toBe("vars: {\n  d2-config: {\n    sketch: true\n  }\n}\na -> b");
  await setRenderOption(page, "motoreDiLayout", "elk");
  await expect.poll(() => lastContent(page)).toBe("vars: {\n  d2-config: {\n    layout-engine: elk\n    sketch: true\n  }\n}\na -> b");
  await setRenderOption(page, "motoreDiLayout", "tala");
  await expect.poll(() => lastContent(page)).toBe("vars: {\n  d2-config: {\n    layout-engine: tala\n    sketch: true\n  }\n}\na -> b");
  expect((await lastRenderOptions(page)).values).toMatchObject({ motoreDiLayout: "tala", aspettoAMano: true });

  await setRenderOption(page, "aspettoAMano", false);
  await setRenderOption(page, "motoreDiLayout", "dagre");
  await expect.poll(() => lastContent(page)).toBe("a -> b");
});

test("a D2 d2-config goes into the existing vars and leaves the other vars alone", async ({ page }) => {
  await openWithStubHost(page);
  await load(page, "d2", "vars: {\n  colore: blu\n}\na -> b");

  await setRenderOption(page, "aspettoAMano", true);
  await expect.poll(() => lastContent(page)).toBe("vars: {\n  d2-config: {\n    sketch: true\n  }\n  colore: blu\n}\na -> b");
  await setRenderOption(page, "aspettoAMano", false);
  await expect.poll(() => lastContent(page)).toBe("vars: {\n  colore: blu\n}\na -> b");
});

test("the D2 theme is chosen by name and written as theme-id, an id outside the catalog is shown as its number", async ({ page }) => {
  await openWithStubHost(page);
  await load(page, "d2", "a -> b");

  await setRenderOption(page, "tema", "Grape Soda");
  await expect.poll(() => lastContent(page)).toBe("vars: {\n  d2-config: {\n    theme-id: 6\n  }\n}\na -> b");
  expect((await lastRenderOptions(page)).values.tema).toBe("Grape Soda");
  await setRenderOption(page, "tema", "Neutral Default");
  await expect.poll(() => lastContent(page)).toBe("a -> b");

  await load(page, "d2", "vars: {\n  d2-config: {\n    theme-id: 200\n  }\n}\na -> b");
  await expect.poll(() => lastRenderOptions(page)).toMatchObject({ values: { tema: "200" } });
  await setRenderOption(page, "tema", "C4");
  await expect.poll(() => lastContent(page)).toBe("vars: {\n  d2-config: {\n    theme-id: 303\n  }\n}\na -> b");
});

test("a D2 d2-config written on one line is read, and rewritten in block form with the same keys on the first change", async ({ page }) => {
  await openWithStubHost(page);
  await load(page, "d2", "vars: { d2-config: { sketch: true; theme-id: 4 } }\na -> b");
  await expect.poll(() => lastRenderOptions(page)).toMatchObject({ values: { aspettoAMano: true, tema: "Cool Classics" } });

  await setRenderOption(page, "motoreDiLayout", "elk");
  await expect.poll(() => lastContent(page)).toBe(
    "vars: {\n  d2-config: {\n    layout-engine: elk\n    sketch: true\n    theme-id: 4\n  }\n}\na -> b",
  );

  await load(page, "d2", "vars: {\n  d2-config: { layout-engine: elk }\n}\na -> b");
  await setRenderOption(page, "aspettoAMano", true);
  await expect.poll(() => lastContent(page)).toBe("vars: {\n  d2-config: {\n    sketch: true\n    layout-engine: elk\n  }\n}\na -> b");
});

test("a D2 Sorgente with the Opzioni di render written renders without error, tala included", async ({ page }) => {
  await openWithStubHost(page);
  await load(page, "d2", "Alpha -> Beta");

  for (const [id, value] of [["tema", "Terminal"], ["aspettoAMano", true], ["motoreDiLayout", "tala"], ["direzione", "right"]] as const) {
    await setRenderOption(page, id, value);
  }

  await expect.poll(() => lastContent(page)).toBe(
    "direction: right\nvars: {\n  d2-config: {\n    layout-engine: tala\n    sketch: true\n    theme-id: 300\n  }\n}\nAlpha -> Beta",
  );
  await expect.poll(() => lastRenderState(page), { timeout: 30_000 }).toEqual({ type: "renderState", ok: true });
  // The Terminal theme written in the Sorgente renders the labels in capitals.
  await expect(anteprima(page).locator("> svg")).toContainText("BETA");
});

test("an export has the Opzioni di render of the Anteprima applied", async ({ page }) => {
  await openWithStubHost(page);
  await load(page, "dot", "digraph {\n  Alfa -> Beta -> Gamma\n}");
  await expect(anteprima(page).locator("svg")).toContainText("Gamma");
  await page.evaluate(() => (window as any).hydragram.setRenderOption({ id: "direzione", value: "LR" }));
  await expect.poll(() => sentToHost(page)).toContainEqual(expect.objectContaining({ type: "contentChanged" }));

  const size = await page.evaluate((svg) => {
    const root = new DOMParser().parseFromString(svg, "image/svg+xml").documentElement;
    return { width: Number(root.getAttribute("width")), height: Number(root.getAttribute("height")) };
  }, await exportedSvg(page));
  expect(size.width).toBeGreaterThan(size.height * 2);
});

const mappa = (page: Page) => page.getByTestId("mappa");
const loadMappa = (page: Page, content: string, aspetto = "chiaro") =>
  load(page, "markdown", content, "affiancato", null, aspetto, { anteprimaMarkdown: "Mappa" });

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
    values: { espansioneMappa: "tutto", anteprimaMarkdown: "Anteprima testo", temaMarkdown: "Sistema" },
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

  await setRenderOption(page, "anteprimaMarkdown", "Mappa");
  await expect(mappa(page)).toContainText("Shop");
  await expect(anteprimaTesto(page)).toBeHidden();
  await setRenderOption(page, "temaMarkdown", "GitHub");
  await setRenderOption(page, "anteprimaMarkdown", "Anteprima testo");
  await expect(anteprimaTesto(page)).toBeVisible();
  await expect(mappa(page)).toBeHidden();

  await expect.poll(() => lastRenderOptions(page)).toMatchObject({ values: { anteprimaMarkdown: "Anteprima testo", temaMarkdown: "GitHub" } });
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
  await expect.poll(() => lastRenderOptions(page)).toMatchObject({ values: { anteprimaMarkdown: "Anteprima testo", temaMarkdown: "Serif" } });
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

const svgText = (page: Page, svg: string) =>
  page.evaluate((svg) => {
    const doc = new DOMParser().parseFromString(svg, "image/svg+xml");
    const root = doc.documentElement;
    return { error: !!doc.querySelector("parsererror"), text: root.textContent ?? "", width: Number(root.getAttribute("width")), height: Number(root.getAttribute("height")) };
  }, svg);

test("a Mappa export is the whole Mappa with the branches expanded or collapsed as on screen, whatever its zoom and pan", async ({ page }) => {
  await openWithStubHost(page);
  await loadMappa(page, "# Shop\n\n## Flusso\n\n### Carrello\n\n## Deploy\n");
  await expect(mappa(page)).toContainText("Carrello");

  await mappa(page).locator("g.markmap-node", { hasText: "Flusso" }).locator("circle").dispatchEvent("click");
  await expect(mappa(page)).not.toContainText("Carrello");
  const before = await svgText(page, await exportedSvg(page));

  const box = (await mappa(page).boundingBox())!;
  await page.mouse.move(box.x + box.width / 2, box.y + box.height / 2);
  await page.mouse.down();
  await page.mouse.move(box.x + box.width / 2 + 300, box.y + box.height / 2 + 200, { steps: 5 });
  await page.mouse.up();
  const after = await svgText(page, await exportedSvg(page));

  expect(before.error).toBe(false);
  for (const text of ["Shop", "Flusso", "Deploy"]) expect(before.text).toContain(text);
  expect(before.text).not.toContain("Carrello");
  expect(after).toEqual(before);

  const png = await exportedPng(page, { scala: 2 });
  expect(Buffer.from(png, "base64").subarray(0, 8)).toEqual(Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]));
  expect(await pngPixel(page, png)).toMatchObject({ width: Math.round(before.width * 2), height: Math.round(before.height * 2) });
});

test("a Mappa export in the dark Aspetto has the dark Mappa colours and background", async ({ page }) => {
  await openWithStubHost(page);
  await loadMappa(page, "# Shop\n\n## Flusso\n");
  await expect(mappa(page)).toContainText("Flusso");

  const png = await exportedPng(page, { aspetto: "scuro" });
  const textColour = await page.evaluate((svg) => {
    const host = document.createElement("div");
    host.innerHTML = svg;
    document.body.append(host);
    const colour = getComputedStyle(host.querySelector("svg")!).color;
    host.remove();
    return colour;
  }, await exportedSvg(page, { aspetto: "scuro" }));

  expect((await pngPixel(page, png, 0, 0)).rgba).toEqual([0x28, 0x2c, 0x34, 255]);
  expect(textColour).toBe("rgb(238, 238, 238)");
});

test("Copia Anteprima of the Anteprima testo is its HTML, light, with diagram blocks as PNG 2x images", async ({ page }) => {
  await openWithStubHost(page);
  await load(page, "markdown", "# Titolo\n\nTesto **forte**\n\n```dot\ndigraph { Alfa -> Beta }\n```\n", "affiancato", null, "scuro");
  await expect(anteprima(page).locator("svg")).toContainText("Beta");

  const { html } = (await page.evaluate(() => (window as any).hydragram.copia())) as { html: string };
  const copied = await page.evaluate((html) => {
    const doc = new DOMParser().parseFromString(html, "text/html");
    return {
      h1: doc.querySelector("h1")?.textContent,
      strong: doc.querySelector("strong")?.textContent,
      svgs: doc.querySelectorAll("svg").length,
      images: [...doc.querySelectorAll("img")].map((img) => ({ src: img.getAttribute("src")!, width: Number(img.getAttribute("width")) })),
    };
  }, html);

  expect(copied).toMatchObject({ h1: "Titolo", strong: "forte", svgs: 0 });
  expect(copied.images).toHaveLength(1);
  const [image] = copied.images;
  expect(image.src).toMatch(/^data:image\/png;base64,/);
  const png = await pngPixel(page, image.src.replace(/^data:image\/png;base64,/, ""));
  expect(png.width).toBe(image.width * 2);
  expect(png.rgba).toEqual([255, 255, 255, 255]);
});

test("in print only the Anteprima testo shows, at its whole length", async ({ page }) => {
  await openWithStubHost(page);
  const paragraphs = Array.from({ length: 80 }, (_, i) => `Paragrafo ${i + 1}`).join("\n\n");
  await load(page, "markdown", `# Titolo\n\n${paragraphs}\n`, "affiancato");
  await expect(anteprimaTesto(page)).toContainText("Paragrafo 80");

  await page.emulateMedia({ media: "print" });

  await expect(sorgente(page)).toBeHidden();
  await expect(mappa(page)).toBeHidden();
  await expect(anteprimaTesto(page)).toBeVisible();
  const { scrollHeight, clientHeight } = await anteprimaTesto(page).evaluate((el) => ({ scrollHeight: el.scrollHeight, clientHeight: el.clientHeight }));
  expect(scrollHeight).toBe(clientHeight);
});

test("before the PDF the Anteprima testo is redrawn in the light variant of its theme, and setAspetto brings the Aspetto back", async ({ page }) => {
  await openWithStubHost(page);
  await load(page, "markdown", "# Titolo\n\n```dot\ndigraph { Alfa -> Beta }\n```\n", "affiancato", null, "scuro", { temaMarkdown: "Serif" });
  const diagramma = anteprimaTesto(page).locator(".diagramma > svg");
  await expect(diagramma).toContainText("Beta");
  const background = () => anteprimaTesto(page).evaluate((el) => getComputedStyle(el).backgroundColor);
  expect(await background()).toBe("rgb(31, 28, 24)");

  await page.evaluate(() => (window as any).hydragram.preparaPdf());

  expect(await background()).toBe("rgb(251, 248, 241)");
  expect((await diagramma.getAttribute("style")) ?? "").not.toContain("invert");

  await page.evaluate(() => (window as any).hydragram.setAspetto("scuro"));
  await expect.poll(background).toBe("rgb(31, 28, 24)");
  await expect.poll(() => diagramma.getAttribute("style")).toContain("invert");
});

test("the Tema editor colours the Sorgente, in the variant of the Aspetto editor", async ({ page }) => {
  await openWithStubHost(page);
  const sfondo = () => page.locator(".cm-editor").evaluate((el) => getComputedStyle(el).backgroundColor);
  await page.evaluate(() =>
    (window as any).hydragram.load({ format: "mermaid", content: "graph TD\n  A --> B", layout: "affiancato", folder: null, aspetto: "chiaro", soloAnteprima: {}, libreria: [], temaEditor: "solarized" }),
  );
  await expect.poll(sfondo).toBe("rgb(253, 246, 227)");

  await page.evaluate(() => (window as any).hydragram.setAspettoEditor("scuro"));
  await expect.poll(sfondo).toBe("rgb(0, 43, 54)");

  await page.evaluate(() => (window as any).hydragram.setTemaEditor("nord"));
  await expect.poll(sfondo).toBe("rgb(46, 52, 64)");
});

test("the Aspetto of the Anteprima leaves the Sorgente in its own variant", async ({ page }) => {
  await openWithStubHost(page);
  const sfondo = () => page.locator(".cm-editor").evaluate((el) => getComputedStyle(el).backgroundColor);
  await page.evaluate(() =>
    (window as any).hydragram.load({ format: "mermaid", content: "graph TD\n  A --> B", layout: "affiancato", folder: null, aspetto: "chiaro", soloAnteprima: {}, libreria: [], aspettoEditor: "scuro" }),
  );
  await expect.poll(sfondo).toBe("rgb(34, 39, 46)");

  await setAspetto(page, "scuro");
  await setAspetto(page, "chiaro");
  await expect.poll(sfondo).toBe("rgb(34, 39, 46)");
  await expect(page.locator("body")).toHaveAttribute("data-aspetto", "chiaro");
});

test("without a Tema editor the Sorgente is GitHub", async ({ page }) => {
  await openWithStubHost(page);
  await load(page, "mermaid", "graph TD\n  A --> B");
  await expect.poll(() => page.locator(".cm-editor").evaluate((el) => getComputedStyle(el).backgroundColor)).toBe("rgb(255, 255, 255)");
});
