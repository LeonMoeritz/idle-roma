// Fetches a file that tools/stamp.py has packed as .xz and unpacks it while it arrives, beside the page, so that nothing waits for it.
// xz makes a city half as big as what browsers can unpack by themselves. In: {url, size of the file, size unpacked}. Out: {at: bytes so far}, {data} or {error}.
self['stream/web'] = self;      // where xz.js looks for ReadableStream
importScripts('xz.js?v=1');
onmessage = async (e) => {
	const { url, size, full } = e.data, stop = new AbortController();
	let idle;
	const alive = () => { clearTimeout(idle); idle = setTimeout(() => stop.abort(), 20000); };   // nothing for so long: give up, the page tries again
	try {
		alive();
		const r = await fetch(url, { signal: stop.signal });
		if (!r.ok) throw new Error(url + ': ' + r.status);
		let come = 0;
		const count = new TransformStream({ transform(part, out) { alive(); come += part.length; postMessage({ at: come }); out.enqueue(part); } });
		const reader = new self['xz-decompress'].XzReadableStream(r.body.pipeThrough(count)).getReader();
		const data = new Uint8Array(full);
		let at = 0;
		for (;;) {
			const { done, value } = await reader.read();
			if (done) break;
			data.set(value, at);
			at += value.length;
		}
		if (at !== full || come !== size) throw new Error(url + ': incomplete');
		postMessage({ data }, [data.buffer]);
	} catch (error) { postMessage({ error: String(error) }); }
	clearTimeout(idle);
};
