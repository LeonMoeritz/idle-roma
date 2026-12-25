// Fetches a file that tools/stamp.py has packed as .xz and unpacks it while it arrives, beside the page, so that nothing waits for it.
// xz makes a city half as big as what browsers can unpack by themselves. In: {id, url, size, full}. Out: {id, at}, {id, data} or {id, error}.
self['stream/web'] = self;      // where xz.js looks for ReadableStream
importScripts('xz.js?v=1');

const CACHE_NAME = 'tourist-tycoon-packs-v1';
const HASHED_XZ = /^(.*\/[^/]+)-([0-9a-f]{12})\.xz(?:\?.*)?$/;
const PROGRESS_BYTES = 65536;
const PROGRESS_MS = 50;

async function openCache() {
	try {
		if (!self.caches) return null;
		return await self.caches.open(CACHE_NAME);
	} catch (e) {
		return null;
	}
}

async function storeAndPrune(cache, url, chunks) {
	if (!cache) return;
	const match = HASHED_XZ.exec(url);
	if (!match) return;
	const prefix = match[1] + '-';
	try {
		const res = new Response(new Blob(chunks, { type: 'application/x-xz' }), { headers: { 'Content-Type': 'application/x-xz' } });
		await cache.put(url, res);
		const keys = await cache.keys();
		await Promise.all(keys.map((req) => {
			const other = req.url;
			if (other !== url && other.startsWith(prefix) && HASHED_XZ.test(other)) return cache.delete(req);
			return null;
		}));
	} catch (e) {
		// Ignore quota/private-mode storage failures.
	}
}

async function unpackResponse(resp, id, url, size, full, keepChunks, onProgress) {
	let come = 0;
	let lastSent = 0;
	let lastTime = 0;
	const chunks = keepChunks ? [] : null;
	const count = new TransformStream({
		transform(part, out) {
			come += part.length;
			if (chunks) chunks.push(part);
			const now = performance.now();
			if (come - lastSent >= PROGRESS_BYTES || now - lastTime >= PROGRESS_MS || come >= size) {
				lastSent = come;
				lastTime = now;
				onProgress(come);
			}
			out.enqueue(part);
		},
	});
	const reader = new self['xz-decompress'].XzReadableStream(resp.body.pipeThrough(count)).getReader();
	const data = new Uint8Array(full);
	let at = 0;
	let finished = false;
	try {
		for (;;) {
			const { done, value } = await reader.read();
			if (done) break;
			if (at + value.length > full) throw new Error(url + ': overflow');
			data.set(value, at);
			at += value.length;
		}
		finished = true;
	} finally {
		if (!finished) await reader.cancel().catch(() => {});
	}
	if (at !== full || come !== size) throw new Error(url + ': incomplete');
	return { data, chunks };
}

onmessage = async (e) => {
	const { id, url, size, full } = e.data;
	const stop = new AbortController();
	let idle;
	const alive = () => { clearTimeout(idle); idle = setTimeout(() => stop.abort(), 20000); };   // nothing for so long: give up, the page tries again
	try {
		const hashed = HASHED_XZ.test(url);
		const cache = hashed ? await openCache() : null;
		if (cache) {
			try {
				const hit = await cache.match(url);
				if (hit && hit.body) {
					const out = await unpackResponse(hit, id, url, size, full, false, (come) => postMessage({ id, at: come }));
					postMessage({ id, data: out.data }, [out.data.buffer]);
					return;
				}
			} catch (cacheErr) {
				await cache.delete(url).catch(() => {});
			}
		}
		alive();
		const r = await fetch(url, { signal: stop.signal });
		if (!r.ok || !r.body) throw new Error(url + ': ' + r.status);
		const out = await unpackResponse(r, id, url, size, full, !!cache, (come) => { alive(); postMessage({ id, at: come }); });
		clearTimeout(idle);
		if (cache && out.chunks) storeAndPrune(cache, url, out.chunks);
		postMessage({ id, data: out.data }, [out.data.buffer]);
	} catch (error) {
		postMessage({ id, error: String(error) });
	} finally {
		clearTimeout(idle);
	}
};
