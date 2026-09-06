export function productName(value?: string): string {
  const name = value?.trim() || "Meridian";
  if (name.length > 80 || /[\u0000-\u001f\u007f<>]/u.test(name))
    throw Error("Invalid product name");
  return name;
}
export const escapeHTML = (value: string) =>
  value.replace(
    /[&<>"']/g,
    (c) =>
      ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" })[
        c
      ]!,
  );
export function publicOrigin(value: string): string {
  const url = new URL(value);
  const loopback = ["127.0.0.1", "localhost"].includes(url.hostname);
  if (
    (url.protocol !== "https:" && !(loopback && url.protocol === "http:")) ||
    url.username ||
    url.password ||
    url.pathname !== "/" ||
    url.search ||
    url.hash
  )
    throw Error("Invalid public origin");
  return url.origin;
}
