// Calls to the local server.
const token = document.querySelector('meta[name=editor-token]').content;
export async function call(method, path, body) {
  const raw = body instanceof ArrayBuffer;
  const r = await fetch(`/api/${path}`, { method, headers: { 'X-Editor-Token': token, ...(body && !raw ? { 'Content-Type': 'application/json' } : {}) }, body: body ? (raw ? body : JSON.stringify(body)) : undefined })
    .catch(() => { throw new Error('The editor server does not answer. Start it again, then reload this page.'); });
  if (r.headers.get('content-type')?.startsWith('model/')) return r.arrayBuffer();
  const data = await r.json(); if (!r.ok && r.status !== 409) throw new Error(data.error || `Error ${r.status}`);
  return { status: r.status, ...(Array.isArray(data) ? { list: data } : data) };
}
export const notice = () => '';
/** A file of the walk mode. */
export const file = async (name) => { const r = await fetch(`walk/${name}`); if (!r.ok) throw new Error(`The file ${name} is missing.`); return r.arrayBuffer(); };
export const events = () => new EventSource(`/api/events?token=${token}`);
