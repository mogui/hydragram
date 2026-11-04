import { expect, test, type Page } from "@playwright/test";
import { crc32, deflateSync, inflateSync } from "node:zlib";

// Excalidraw files in the formats written by upstream Excalidraw: the scene is embedded in an SVG comment
// or in a PNG tEXt chunk as {version, encoding: "bstring", compressed, encoded: zlib-deflated JSON}.

const MIME = "application/vnd.excalidraw+json";

const rettangolo = (id: string, x = 10) => ({ id, type: "rectangle", x, y: 10, width: 100, height: 60, version: 1, versionNonce: 1 });

const scena = (elements: object[], appState: object = { viewBackgroundColor: "#ffffff" }) =>
  JSON.stringify({ type: "excalidraw", version: 2, source: "test", elements, appState, files: {} });

const encodePayload = (json: string) =>
  JSON.stringify({ version: "1", encoding: "bstring", compressed: true, encoded: deflateSync(Buffer.from(json)).toString("latin1") });

const decodePayload = (payload: string) => {
  const { encoded } = JSON.parse(payload);
  return JSON.parse(inflateSync(Buffer.from(encoded, "latin1")).toString("utf8"));
};

const svgFile = (json: string) =>
  `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 120 80"><!-- svg-source:excalidraw --><metadata>` +
  `<!-- payload-type:${MIME} --><!-- payload-version:2 --><!-- payload-start -->` +
  Buffer.from(encodePayload(json), "latin1").toString("base64") +
  `<!-- payload-end --></metadata><rect width="120" height="80" fill="#ffffff"/></svg>`;

const sceneOfSvg = (svg: string) => {
  const match = svg.match(/<!-- payload-start -->\s*(.+?)\s*<!-- payload-end -->/);
  if (!match) throw new Error("no embedded scene");
  return decodePayload(Buffer.from(match[1], "base64").toString("latin1"));
};

const PNG_1X1 = Buffer.from(
  "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8/5+hHgAHggJ/PchI7wAAAABJRU5ErkJggg==",
  "base64",
);

function pngChunks(png: Buffer) {
  const chunks: { type: string; data: Buffer }[] = [];
  for (let at = 8; at < png.length; ) {
    const length = png.readUInt32BE(at);
    chunks.push({ type: png.toString("latin1", at + 4, at + 8), data: png.subarray(at + 8, at + 8 + length) });
    at += 12 + length;
  }
  return chunks;
}

function pngFile(json: string) {
  const data = Buffer.from(`${MIME}\0${encodePayload(json)}`, "latin1");
  const typeAndData = Buffer.concat([Buffer.from("tEXt"), data]);
  const chunk = Buffer.alloc(12 + data.length);
  chunk.writeUInt32BE(data.length, 0);
  typeAndData.copy(chunk, 4);
  chunk.writeUInt32BE(crc32(typeAndData), 8 + data.length);
  const iend = PNG_1X1.length - 12;
  return Buffer.concat([PNG_1X1.subarray(0, iend), chunk, PNG_1X1.subarray(iend)]);
}

const sceneOfPng = (png: Buffer) => {
  const text = pngChunks(png).find((c) => c.type === "tEXt" && c.data.toString("latin1").startsWith(`${MIME}\0`));
  if (!text) throw new Error("no embedded scene");
  return decodePayload(text.data.toString("latin1").slice(MIME.length + 1));
};

const ids = (scene: { elements: { id: string; isDeleted?: boolean }[] }) => scene.elements.filter((e) => !e.isDeleted).map((e) => e.id);

async function openWithStubHost(page: Page) {
  await page.addInitScript(() => {
    const sent: unknown[] = [];
    (window as any).sentToHost = sent;
    (window as any).webkit = { messageHandlers: { hydragram: { postMessage: (m: unknown) => sent.push(m) } } };
  });
  await page.goto("/");
}

const sentToHost = (page: Page) => page.evaluate(() => (window as any).sentToHost as any[]);
const sceneChanges = async (page: Page) => (await sentToHost(page)).filter((m) => m.type === "sceneChanged").length;

/** Loads an Excalidraw file as the host does: its bytes in base64. */
async function load(page: Page, bytes: Buffer | string, aspetto = "chiaro", libreria: object[] = []) {
  const content = Buffer.from(bytes).toString("base64");
  await page.evaluate(
    ({ content, aspetto, libreria }) =>
      (window as any).hydragram.load({ format: "excalidraw", content, layout: "affiancato", folder: null, aspetto, soloAnteprima: {}, libreria }),
    { content, aspetto, libreria },
  );
}

const loaded = async (page: Page) => {
  await expect.poll(() => sentToHost(page)).toContainEqual({ type: "renderState", ok: true });
  await expect(page.locator(".excalidraw canvas").first()).toBeVisible();
};

/** What Cmd+S writes: the bytes the page produces for the host. */
const save = async (page: Page) => Buffer.from(await page.evaluate(() => (window as any).hydragram.save()), "base64");

const reload = (page: Page, bytes: Buffer | string) =>
  page.evaluate((content) => (window as any).hydragram.reload({ content, changedLines: [] }), Buffer.from(bytes).toString("base64"));

const zoom = (page: Page) => page.locator(".excalidraw").getByText(/^\d+%$/);

test("an .excalidraw.svg opens its embedded scene and saving rewrites an SVG that keeps the scene", async ({ page }) => {
  const external: string[] = [];
  page.on("request", (request) => {
    if (!request.url().startsWith("http://localhost") && !request.url().startsWith("data:") && !request.url().startsWith("blob:")) {
      external.push(request.url());
    }
  });
  await openWithStubHost(page);
  await load(page, svgFile(scena([rettangolo("rettangolo-1")])));
  await loaded(page);

  const saved = (await save(page)).toString("utf8");

  expect(saved).toMatch(/^<svg/);
  expect(ids(sceneOfSvg(saved))).toEqual(["rettangolo-1"]);
  expect(external).toEqual([]);
});

test("an .excalidraw.png opens its embedded scene and saving rewrites a PNG that keeps the scene", async ({ page }) => {
  await openWithStubHost(page);
  await load(page, pngFile(scena([rettangolo("rettangolo-1")])));
  await loaded(page);

  const saved = await save(page);

  expect(saved.subarray(0, 8)).toEqual(PNG_1X1.subarray(0, 8));
  expect(ids(sceneOfPng(saved))).toEqual(["rettangolo-1"]);
});

test("an .excalidraw file is saved as Excalidraw JSON", async ({ page }) => {
  await openWithStubHost(page);
  await load(page, scena([rettangolo("rettangolo-1")]));
  await loaded(page);

  const saved = JSON.parse((await save(page)).toString("utf8"));

  expect(saved.type).toBe("excalidraw");
  expect(ids(saved)).toEqual(["rettangolo-1"]);
});

for (const [variant, bytes] of [
  ["an SVG", '<svg xmlns="http://www.w3.org/2000/svg"><rect width="10" height="10"/></svg>'],
  ["a PNG", PNG_1X1],
  ["a JSON", "{ non è json"],
] as const) {
  test(`${variant} file without a valid scene reports the opening error and shows no canvas`, async ({ page }) => {
    await openWithStubHost(page);
    await load(page, bytes);

    await expect.poll(() => sentToHost(page)).toContainEqual({ type: "openError", message: "Nessuna scena Excalidraw valida nel file." });
    await expect(page.locator(".excalidraw")).toHaveCount(0);
  });
}

test("the Aspetto is never written to the file and image variants keep their own export settings", async ({ page }) => {
  await openWithStubHost(page);
  await load(page, scena([rettangolo("rettangolo-1")]), "scuro");
  await loaded(page);
  await page.evaluate(() => (window as any).hydragram.setAspetto("scuro"));

  const json = JSON.parse((await save(page)).toString("utf8"));
  expect(json.appState.theme).toBeUndefined();

  await load(page, svgFile(scena([rettangolo("rettangolo-1")])), "scuro");
  await expect(page.locator(".excalidraw.theme--dark")).toBeVisible();
  const svg = (await save(page)).toString("utf8");
  expect(svg).toContain('fill="#ffffff"');
  expect(svg).not.toContain("invert(");
  expect(sceneOfSvg(svg).appState.theme).toBeUndefined();
});

test("the canvas follows the Aspetto", async ({ page }) => {
  await openWithStubHost(page);
  await load(page, scena([]));
  await loaded(page);
  await expect(page.locator(".excalidraw.theme--dark")).toHaveCount(0);

  await page.evaluate(() => (window as any).hydragram.setAspetto("scuro"));

  await expect(page.locator(".excalidraw.theme--dark")).toBeVisible();
  expect(await sceneChanges(page)).toBe(0);
});

test("the Griglia option is read from the file and written in its appState as a modification", async ({ page }) => {
  await openWithStubHost(page);
  await load(page, scena([rettangolo("rettangolo-1")]));
  await loaded(page);
  await expect.poll(() => sentToHost(page)).toContainEqual({ type: "renderOptions", values: { griglia: false }, disabled: {} });

  await page.evaluate(() => (window as any).hydragram.setRenderOption({ id: "griglia", value: true }));

  await expect.poll(() => sentToHost(page)).toContainEqual({ type: "renderOptions", values: { griglia: true }, disabled: {} });
  expect(await sceneChanges(page)).toBe(1);
  expect(JSON.parse((await save(page)).toString("utf8")).appState.gridModeEnabled).toBe(true);
});

test("drawing on the canvas is a modification, selecting and scrolling are not", async ({ page }) => {
  await openWithStubHost(page);
  await load(page, scena([rettangolo("rettangolo-1")]));
  await loaded(page);
  const canvas = page.locator(".excalidraw canvas.interactive");

  await canvas.click({ position: { x: 600, y: 400 } });
  await page.keyboard.press("Meta+a");
  await page.mouse.wheel(0, 200);
  await page.waitForTimeout(300);
  expect(await sceneChanges(page)).toBe(0);

  await page.keyboard.press("r");
  await page.mouse.move(300, 300);
  await page.mouse.down();
  await page.mouse.move(400, 380, { steps: 5 });
  await page.mouse.up();

  await expect.poll(() => sceneChanges(page)).toBeGreaterThan(0);
  expect(ids(JSON.parse((await save(page)).toString("utf8")))).toHaveLength(2);
});

test("a Ricarica replaces the scene keeping zoom, is not a modification, and Cmd+Z brings the previous scene back", async ({ page }) => {
  await openWithStubHost(page);
  await load(page, scena([rettangolo("prima")]));
  await loaded(page);
  await page.locator(".excalidraw canvas.interactive").click({ position: { x: 600, y: 400 } });
  await page.keyboard.press("Meta+Equal");
  await expect(zoom(page)).toHaveText("110%");

  await reload(page, scena([rettangolo("dopo", 200)]));

  await expect.poll(async () => ids(JSON.parse((await save(page)).toString("utf8")))).toEqual(["dopo"]);
  await expect(zoom(page)).toHaveText("110%");
  expect(await sceneChanges(page)).toBe(0);

  await page.keyboard.press("Meta+z");

  await expect.poll(() => sceneChanges(page)).toBeGreaterThan(0);
  expect(ids(JSON.parse((await save(page)).toString("utf8")))).toEqual(["prima"]);
});

/** A v2 library item, as stored in the Libreria. */
const elementoLibreria = (id: string, elementId: string) => ({ id, status: "unpublished", created: 1, elements: [rettangolo(elementId)] });

const libreriaChanges = async (page: Page) => (await sentToHost(page)).filter((m) => m.type === "libreriaChanged");

const elementiLibreria = (page: Page) => page.locator(".library-unit:not(.library-unit--skeleton) svg");

const apriLibreria = (page: Page) => page.locator(".default-sidebar-trigger").click();

test("the Libreria given by the host is shown in the Libreria panel", async ({ page }) => {
  await openWithStubHost(page);
  await load(page, scena([rettangolo("rettangolo-1")]), "chiaro", [elementoLibreria("a", "forma-a"), elementoLibreria("b", "forma-b")]);
  await loaded(page);

  await apriLibreria(page);

  await expect(elementiLibreria(page)).toHaveCount(2);
});

test("adding the selection to the Libreria sends the whole Libreria to the host, and is not a modification", async ({ page }) => {
  await openWithStubHost(page);
  await load(page, scena([{ ...rettangolo("pieno"), backgroundColor: "#ff8800", fillStyle: "solid" }]), "chiaro", [elementoLibreria("a", "forma-a")]);
  await loaded(page);
  const canvas = page.locator(".excalidraw canvas.interactive");
  await canvas.click({ position: { x: 600, y: 400 } });
  await page.keyboard.press("Meta+a");

  await canvas.click({ button: "right", position: { x: 60, y: 40 } });
  await page.getByText("Add to library").click();

  await expect.poll(async () => (await libreriaChanges(page)).at(-1)?.items.length).toBe(2);
  const items = (await libreriaChanges(page)).at(-1).items;
  expect(items.flatMap((item: any) => item.elements.map((e: any) => e.id))).toEqual(expect.arrayContaining(["forma-a", "pieno"]));
  expect(await sceneChanges(page)).toBe(0);
});

test("a Libreria changed in another Documento replaces the panel without being sent back", async ({ page }) => {
  await openWithStubHost(page);
  await load(page, scena([rettangolo("rettangolo-1")]), "chiaro", [elementoLibreria("a", "forma-a")]);
  await loaded(page);
  await apriLibreria(page);
  await expect(elementiLibreria(page)).toHaveCount(1);
  const before = (await libreriaChanges(page)).length;

  await page.evaluate((items) => (window as any).hydragram.setLibreria(items), [elementoLibreria("a", "forma-a"), elementoLibreria("c", "forma-c"), elementoLibreria("d", "forma-d")]);

  await expect(elementiLibreria(page)).toHaveCount(3);
  await page.waitForTimeout(300);
  expect((await libreriaChanges(page)).length).toBe(before);
  expect(await sceneChanges(page)).toBe(0);
});

/** Byte esportati by the page for the host, as `window.hydragram.export` resolves them. */
async function exported(page: Page, args: object) {
  const result = await page.evaluate(
    (args) => (window as any).hydragram.export({ scala: 1, sfondoTrasparente: false, aspetto: "chiaro", incorporaScena: false, soloSelezione: false, ...args }),
    args,
  );
  return Buffer.from(result.data, "base64");
}

const selections = async (page: Page) => (await sentToHost(page)).filter((m) => m.type === "selezione");

for (const tipo of ["svg", "png"] as const) {
  test(`${tipo.toUpperCase()} export with Incorpora scena reopens with the scene`, async ({ page }) => {
    await openWithStubHost(page);
    await load(page, scena([rettangolo("rettangolo-1"), rettangolo("rettangolo-2", 200)]));
    await loaded(page);

    const embedded = await exported(page, { tipo, incorporaScena: true });
    await load(page, embedded);

    // Reopened as the same image variant, so saving rewrites it with the scene.
    const reopened = async () => {
      const saved = await save(page).catch(() => undefined);
      if (!saved) return undefined;
      return ids(tipo === "svg" ? sceneOfSvg(saved.toString("utf8")) : sceneOfPng(saved));
    };
    await expect.poll(reopened).toEqual(["rettangolo-1", "rettangolo-2"]);
  });
}

test("an export without Incorpora scena is a plain image without the scene", async ({ page }) => {
  await openWithStubHost(page);
  await load(page, scena([rettangolo("rettangolo-1")]));
  await loaded(page);

  const svg = (await exported(page, { tipo: "svg" })).toString("utf8");
  const png = await exported(page, { tipo: "png", scala: 2 });

  expect(svg).toMatch(/^<svg/);
  expect(() => sceneOfSvg(svg)).toThrow();
  expect(png.subarray(0, 8)).toEqual(PNG_1X1.subarray(0, 8));
  expect(() => sceneOfPng(png)).toThrow();
});

test("the page tells the host how many elements are selected, and Solo selezione exports only those, with their bound text", async ({ page }) => {
  await openWithStubHost(page);
  const etichetta = {
    id: "etichetta", type: "text", x: 230, y: 220, width: 40, height: 20, version: 1, versionNonce: 1,
    text: "Ciao", originalText: "Ciao", fontSize: 16, fontFamily: 1, textAlign: "center", verticalAlign: "middle", containerId: "scelto",
  };
  await load(page, scena([{ ...rettangolo("scelto", 200), y: 200, boundElements: [{ id: "etichetta", type: "text" }] }, etichetta, { ...rettangolo("escluso", 500), y: 200 }]));
  await loaded(page);
  const canvas = page.locator(".excalidraw canvas.interactive");
  const box = (await canvas.boundingBox())!;

  await page.mouse.move(box.x + 150, box.y + 150);
  await page.mouse.down();
  await page.mouse.move(box.x + 350, box.y + 300, { steps: 5 });
  await page.mouse.up();

  await expect.poll(async () => (await selections(page)).at(-1)).toEqual({ type: "selezione", elementi: 1 });
  expect(await sceneChanges(page)).toBe(0);
  const svg = (await exported(page, { tipo: "svg", incorporaScena: true, soloSelezione: true })).toString("utf8");
  expect(ids(sceneOfSvg(svg))).toEqual(["scelto", "etichetta"]);
  const tutto = (await exported(page, { tipo: "svg", incorporaScena: true })).toString("utf8");
  expect(ids(sceneOfSvg(tutto))).toEqual(["scelto", "etichetta", "escluso"]);

  await page.mouse.click(box.x + 700, box.y + 500);

  await expect.poll(async () => (await selections(page)).at(-1)).toEqual({ type: "selezione", elementi: 0 });
});

test.describe("on an Italian Mac", () => {
  test.use({ locale: "it-IT" });

  test("Excalidraw speaks Italian", async ({ page }) => {
    await openWithStubHost(page);
    await load(page, scena([rettangolo("pieno")]), "chiaro");
    await loaded(page);
    const canvas = page.locator(".excalidraw canvas.interactive");
    await canvas.click({ position: { x: 600, y: 400 } });
    await page.keyboard.press("Meta+a");
    await canvas.click({ button: "right", position: { x: 60, y: 40 } });

    await expect(page.getByText("Aggiungi alla libreria")).toBeVisible();
  });
});
