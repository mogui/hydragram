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

test("a loaded Documento shows its Sorgente and reports a successful render", async ({ page }) => {
  await openWithStubHost(page);
  await page.evaluate(() => (window as any).hydragram.load({ format: "mermaid", content: "graph TD\nA-->B" }));

  await expect(page.getByRole("textbox")).toHaveValue("graph TD\nA-->B");
  expect(await sentToHost(page)).toContainEqual({ type: "renderState", ok: true });
});

test("editing the Sorgente reports the modified content to the host", async ({ page }) => {
  await openWithStubHost(page);
  await page.evaluate(() => (window as any).hydragram.load({ format: "mermaid", content: "graph TD" }));

  await page.getByRole("textbox").press("End");
  await page.getByRole("textbox").pressSequentially("\nA-->B");

  expect(await sentToHost(page)).toContainEqual({ type: "contentChanged", content: "graph TD\nA-->B" });
});
