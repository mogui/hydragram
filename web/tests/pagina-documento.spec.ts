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

const templates = {
  mermaid: "template.mmd",
  plantuml: "template.puml",
  dot: "template.gv",
  markdown: "template.md",
  excalidraw: "template.excalidraw",
};

for (const [format, file] of Object.entries(templates)) {
  test(`the ${format} template of Cmd+N opens and renders without error`, async ({ page }) => {
    const content = readFileSync(new URL(`../../Resources/templates/${file}`, import.meta.url), "utf8");
    await openWithStubHost(page);
    await load(page, format, content);

    await expect.poll(() => sentToHost(page)).toContainEqual({ type: "renderState", ok: true });
    expect(await sentToHost(page)).not.toContainEqual(expect.objectContaining({ ok: false }));
    if (["mermaid", "plantuml", "dot"].includes(format)) await expect(anteprima(page).locator("svg")).toContainText("Fine");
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
