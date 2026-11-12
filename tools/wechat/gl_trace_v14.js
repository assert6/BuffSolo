// Diagnostic-only. Measures EXISTING calls; issues no GL queries or sync calls.
// Date.now is intentional: this template's performance.now uses seconds.
(function () {
    const names = [
        'compileShader', 'linkProgram', 'getShaderParameter', 'getProgramParameter',
        'getShaderInfoLog', 'getProgramInfoLog', 'getUniformLocation', 'getAttribLocation',
        'getParameter', 'getError', 'checkFramebufferStatus',
        'bufferData', 'bufferSubData', 'texImage2D', 'texSubImage2D',
        'texStorage2D', 'compressedTexImage2D', 'compressedTexSubImage2D',
        'renderbufferStorage', 'renderbufferStorageMultisample',
        'drawArrays', 'drawElements', 'drawArraysInstanced', 'drawElementsInstanced',
        'blitFramebuffer', 'readPixels', 'getBufferSubData', 'clientWaitSync',
        'finish', 'flush', 'commit'
    ];
    const calls = new Float64Array(names.length);
    const elapsed = new Float64Array(names.length);
    const maxima = new Float64Array(names.length);
    const installed = new WeakSet();
    let active = false;
    let measuring = false;
    let contexts = 0;
    let hooks = 0;
    let failures = 0;
    let started = 0;
    let longest = -1;
    let longestMs = 0;
    let bufferBytes = 0;
    let largestBuffer = 0;

    function uploadSize(name, args) {
        const data = args[name === 'bufferData' ? 1 : 2];
        if (typeof data === 'number') return name === 'bufferData' ? data : 0;
        if (!data || typeof data.byteLength !== 'number') return 0;
        const bpe = data.BYTES_PER_ELEMENT || 1;
        const offset = Number(args[3] || 0);
        // WebGL 2's optional length is in elements; length 0 means remainder.
        const length = Number(args[4] || 0);
        return length > 0 ? length * bpe : Math.max(0, data.byteLength - offset * bpe);
    }

    const probe = {
        install(gl) {
            if (!gl || installed.has(gl)) return;
            installed.add(gl);
            contexts++;
            names.forEach((name, index) => {
                let original;
                try { original = gl[name]; } catch (_) { failures++; return; }
                if (typeof original !== 'function') return;
                const wrapped = function () {
                    if (!active || measuring) return original.apply(this, arguments);
                    const before = Date.now();
                    measuring = true;
                    try { return original.apply(this, arguments); }
                    finally {
                        measuring = false;
                        const ms = Math.max(0, Date.now() - before);
                        calls[index]++;
                        elapsed[index] += ms;
                        maxima[index] = Math.max(maxima[index], ms);
                        if (ms > longestMs) { longestMs = ms; longest = index; }
                        if (name === 'bufferData' || name === 'bufferSubData') {
                            let bytes = 0;
                            try { bytes = uploadSize(name, arguments); } catch (_) { /* Preserve original errors. */ }
                            bufferBytes += bytes;
                            largestBuffer = Math.max(largestBuffer, bytes);
                        }
                    }
                };
                try {
                    gl[name] = wrapped;
                    if (gl[name] === wrapped) hooks++;
                    else failures++;
                } catch (_) { failures++; }
            });
        },
        begin_render(enabled) {
            active = !!enabled;
            calls.fill(0); elapsed.fill(0); maxima.fill(0);
            longest = -1; longestMs = 0; bufferBytes = 0; largestBuffer = 0;
            started = Date.now();
        },
        end_render(capture) {
            const wasActive = active;
            active = false;
            if (!capture || !wasActive) return '';
            const entries = [];
            let totalMs = 0;
            let totalCalls = 0;
            for (let i = 0; i < names.length; i++) {
                totalMs += elapsed[i]; totalCalls += calls[i];
                if (calls[i]) entries.push({name: names[i], calls: calls[i], ms: elapsed[i], max_ms: maxima[i]});
            }
            entries.sort((a, b) => b.ms - a.ms || b.max_ms - a.max_ms || b.calls - a.calls);
            const count = name => calls[names.indexOf(name)];
            return JSON.stringify({contexts, hooks, failed_hooks: failures, measured_calls: totalCalls,
                wall_ms: Math.max(0, Date.now() - started), gl_ms: totalMs,
                slowest: longest >= 0 ? names[longest] : 'none >=1ms', slowest_ms: longestMs,
                compile: count('compileShader'), link: count('linkProgram'),
                buffer_calls: count('bufferData') + count('bufferSubData'), buffer_bytes: bufferBytes, largest_buffer: largestBuffer,
                texture_calls: count('texImage2D') + count('texSubImage2D') + count('texStorage2D') + count('compressedTexImage2D') + count('compressedTexSubImage2D'),
                top: entries.slice(0, 3)});
        }
    };
    GameGlobal.buffsoloGLTrace = probe;
})();
