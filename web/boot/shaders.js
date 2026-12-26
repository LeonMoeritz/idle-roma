// Shader programs are what a phone waits for longest at the start: Godot asks for one after the other and waits for each.
// tools/shader_list.js has written down which ones it will ask for. Here the graphics card gets all of them at once, while the game is
// still being downloaded, and when Godot asks for one it is ready. One that is not in the list is built as ever.
// Godot also builds every shader four times for a sky that is mirrored in things (USE_RADIANCE_MAP). There is none in this
// game and these are never drawn, so all of them are the same empty program.
// With ?globals=block at the end of the address: Godot keeps the values all shaders share (time, night, rain, sun ...) in a texture, and every use
// of one in every pixel is a look into it. Here they lie in a block of uniforms instead. AMD's compiler counts 3 to 7 % less work for the shaders of the city;
// where the processor draws it is slower. Not on by itself as long as nobody has measured it on a real card.
(function () {
	if (!window.WebGL2RenderingContext) return;
	const P = WebGL2RenderingContext.prototype, real = {};
	for (const k of ['createShader', 'shaderSource', 'compileShader', 'getShaderParameter', 'createProgram', 'attachShader', 'linkProgram', 'deleteProgram', 'getProgramParameter', 'getUniformBlockIndex', 'uniformBlockBinding', 'getAttachedShaders', 'detachShader']) real[k] = P[k];
	const HEAD = '#version 300 es\nprecision highp float;\n', EMPTY = [HEAD + 'void main() { gl_Position = vec4(2.0); }', HEAD + 'out vec4 c; void main() { c = vec4(0.0); }'];
	const ready = new Map();        // both texts -> programs that wait to be asked for
	const linkedKeys = new Set();   // programs Godot already linked before begin() ran
	const key = (a, b) => a.length + ' ' + b.length + ' ' + a + b;
	const ordered = [];
	let empty = null, parallel = null;
	const SHARED = 'global_shader_uniforms(m_g_', WIDE = 1024, KEPT = 256, SLOT = 23, BLOCK = 'layout(std140) uniform TouristTycoonShared { highp vec4 shared_[' + KEPT + ']; };\n#define shared_value(i) shared_[int(i)]\n';
	let block = null, able = /[?&]globals=block/.test(location.search) ? null : false;
	function software(gl) {
		const card = gl.getExtension('WEBGL_debug_renderer_info');
		return /swiftshader|llvmpipe|softpipe|basic render|software/i.test(String(gl.getParameter(card ? card.UNMASKED_RENDERER_WEBGL : gl.RENDERER)));
	}
	function shared(gl, text) {
		if (able === null) able = gl.getParameter(gl.MAX_UNIFORM_BLOCK_SIZE) >= KEPT * 16 && gl.getParameter(gl.MAX_UNIFORM_BUFFER_BINDINGS) > SLOT;
		if (!able || text.indexOf(SHARED) < 0) return text;
		const at = text.indexOf('\n', text.indexOf('#define global_shader_uniforms(')) + 1;
		return at ? text.slice(0, at) + BLOCK + text.slice(at).split(SHARED).join('shared_value(m_g_') : text;
	}
	// The first time Godot asks for something of a program it has to be finished: the time to tell it where the block is, or to do without
	function finish(gl, p) {
		const texts = p.texts;
		p.texts = null;
		if (real.getProgramParameter.call(gl, p, gl.LINK_STATUS)) {
			const i = real.getUniformBlockIndex.call(gl, p, 'TouristTycoonShared');
			if (i !== gl.INVALID_INDEX) real.uniformBlockBinding.call(gl, p, i, SLOT);
			return;
		}
		able = false;
		for (const s of real.getAttachedShaders.call(gl, p)) real.detachShader.call(gl, p, s);
		fill(gl, p, ...texts);
	}
	function fill(gl, p, vertex, fragment) {
		for (const [kind, text] of [[gl.VERTEX_SHADER, vertex], [gl.FRAGMENT_SHADER, fragment]]) {
			const s = real.createShader.call(gl, kind);
			real.shaderSource.call(gl, s, text);
			real.compileShader.call(gl, s);
			real.attachShader.call(gl, p, s);
			gl.deleteShader(s);
		}
		real.linkProgram.call(gl, p);     // and nobody asks how it went: the answer would have to be waited for
	}
	function start(gl, p, vertex, fragment) {
		const a = shared(gl, vertex), b = shared(gl, fragment);
		if (a !== vertex || b !== fragment) p.texts = [vertex, fragment];
		fill(gl, p, a, b);
		return p;
	}
	function known(gl, p) {
		const q = p && p.stand || p;
		if (q && q.texts) finish(gl, q);
		return q;
	}
	const whole = P.texImage2D, part = P.texSubImage2D;
	P.texImage2D = function (...a) {
		if (a[2] === this.RGBA32F && a[3] === WIDE && a[4] === 64) {
			block = this.createBuffer();
			this.bindBuffer(this.COPY_WRITE_BUFFER, block);
			this.bufferData(this.COPY_WRITE_BUFFER, KEPT * 16, this.DYNAMIC_DRAW);
			this.bindBuffer(this.COPY_WRITE_BUFFER, null);
			this.bindBufferBase(this.UNIFORM_BUFFER, SLOT, block);
		}
		return whole.apply(this, a);
	};
	P.texSubImage2D = function (...a) {
		if (block && a[4] === WIDE && a[3] === 0 && a[7] === this.FLOAT && a[8]) {
			this.bindBuffer(this.COPY_WRITE_BUFFER, block);
			this.bufferSubData(this.COPY_WRITE_BUFFER, 0, a[8], a[9] || 0, KEPT * 4);
			this.bindBuffer(this.COPY_WRITE_BUFFER, null);
		}
		return part.apply(this, a);
	};
	function build(gl, vertex, fragment) {
		return start(gl, real.createProgram.call(gl), vertex, fragment);
	}
	// `list`: what tools/shader_list.js has written
	function begin(canvas, list) {
		const gl = canvas.getContext('webgl2', list.context);
		if (!gl) return;
		parallel = gl.getExtension('KHR_parallel_shader_compile');
		// they differ where the processor has to draw (Quality.no_card()), and where the city is drawn less fine than the screen (PIXELS and handheld() in scripts/quality.gd)
		const phone = /iPhone|iPad|iPod|Android/.test(navigator.userAgent) || /Macintosh/.test(navigator.userAgent) && navigator.maxTouchPoints > 1;
		let low = false;            // no effects at all: the player chose so last time
		try { low = localStorage.getItem('touristTycoonLow') === '1'; } catch (e) {}
		const kind = (low ? 'low' : software(gl) ? 'none' : 'card') + (innerWidth * innerHeight * devicePixelRatio ** 2 > (low ? phone ? 2.6e6 : 3.7e6 : phone ? 1.5e6 : 2.2e6) ? '' : ' fine');
		for (const [a, b] of list.programs[kind]) {
			if ((phone || /Mac/.test(navigator.userAgent)) && list.texts[a].includes('#define MODE_RENDER_DEPTH\n')) continue;      // only Windows and Linux draw the depth first (project.godot)
			const k = key(list.texts[a], list.texts[b]);
			if (linkedKeys.has(k)) continue;
			ready.has(k) || ready.set(k, []);
			const p = build(gl, list.texts[a], list.texts[b]);
			ready.get(k).push(p);
			ordered.push([gl, p]);
		}
	}
	P.createShader = function (kind) { const s = real.createShader.call(this, kind); if (s) s.kind = kind; return s; };
	P.shaderSource = function (s, text) { s.text = text; };
	P.compileShader = function (s) {};      // only when it is clear that it is needed
	P.getShaderParameter = function (s, what) { return what === this.COMPILE_STATUS && !s.sent ? true : real.getShaderParameter.call(this, s, what); };
	P.attachShader = function (p, s) { (p.parts = p.parts || []).push(s); };
	P.linkProgram = function (p) {
		const parts = p.parts || [], a = parts.find((s) => s.kind === this.VERTEX_SHADER), b = parts.find((s) => s.kind === this.FRAGMENT_SHADER);
		if (a && b && !p.feedback) {
			if (b.text.indexOf('#define USE_RADIANCE_MAP\n') > 0) { p.stand = empty = empty || build(this, ...EMPTY); return; }
			const k = key(a.text, b.text);
			const waiting = ready.get(k);
			if (waiting && waiting.length) { p.stand = waiting.pop(); return; }
			linkedKeys.add(k);
			if (ready.size) window.touristTycoonLate = (window.touristTycoonLate || 0) + 1;
			start(this, p, a.text, b.text);
			return;
		}
		for (const s of parts) {
			if (!s.sent) { real.shaderSource.call(this, s, s.text); real.compileShader.call(this, s); s.sent = true; }
			real.attachShader.call(this, p, s);
		}
		real.linkProgram.call(this, p);
	};
	P.deleteProgram = function (p) {
		if (p && p.stand && p.stand !== empty) real.deleteProgram.call(this, p.stand);
		real.deleteProgram.call(this, p);
	};
	const feedback = P.transformFeedbackVaryings;
	P.transformFeedbackVaryings = function (p, ...a) { p.feedback = true; return feedback.call(this, p, ...a); };
	const use = P.useProgram;
	P.useProgram = function (p) { use.call(this, known(this, p)); };
	for (const k of ['getProgramParameter', 'getProgramInfoLog', 'getUniformLocation', 'getUniformBlockIndex', 'uniformBlockBinding', 'getActiveUniform', 'getActiveUniforms',
		'getActiveUniformBlockParameter', 'getActiveUniformBlockName', 'getActiveAttrib', 'getAttribLocation', 'getUniformIndices', 'getUniform', 'validateProgram']) {
		const f = P[k];
		P[k] = function (p, ...a) { return f.call(this, known(this, p), ...a); };
	}
	window.touristTycoonShaders = {
		begin,
		left() {      // how many the graphics card is still working on, for Quality.warm_up(). Asking does not wait for it.
			while (parallel && ordered.length && real.getProgramParameter.call(...ordered[ordered.length - 1], parallel.COMPLETION_STATUS_KHR)) ordered.pop();
			return parallel ? ordered.length : 0;
		},
	};
}());
