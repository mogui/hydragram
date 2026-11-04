export function bytesOf(base64: string) {
  return Uint8Array.from(atob(base64), (c) => c.charCodeAt(0));
}

/** In chunks: `String.fromCharCode(...bytes)` of a large image would overflow the call stack. */
export function base64Of(bytes: Uint8Array) {
  let binary = "";
  for (let at = 0; at < bytes.length; at += 0x8000) binary += String.fromCharCode(...bytes.subarray(at, at + 0x8000));
  return btoa(binary);
}
