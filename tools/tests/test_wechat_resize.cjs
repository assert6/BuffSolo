// Run after prepare_wechat_diagnostics.py. Exercise extracted shipped template code.
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');
const root = path.resolve(__dirname, '../..');
const output = path.resolve(process.argv[2] || path.join(root, 'build/wechat-diagnostics'));
let checks = 0;
function check(value, message) { assert.ok(value, message); checks++; }
function screenCode(file) {
    const text = fs.readFileSync(file, 'utf8');
    return text.slice(text.indexOf('var GodotDisplayScreen='), text.indexOf(';var GodotInputGamepads=')) + ';';
}
function fixture(code, width, height, dpr, policy = 2) {
    let w = 0, h = 0;
    const stats = { writes: 0, glUpdateRequests: 0, windowInfoCalls: 0 };
    const info = { windowWidth: width, windowHeight: height, pixelRatio: dpr };
    const canvas = {style: {}, get width() { return w; }, set width(v) { w = Math.trunc(v); stats.writes++; },
        get height() { return h; }, set height(v) { h = Math.trunc(v); stats.writes++; }};
    const context = {
        GameGlobal: {buffsoloDiagnostic: {sizeChecks: 0, resizeRequests: 0}},
        GodotConfig: {canvas, canvas_resize_policy: policy},
        wx: {getWindowInfo() { stats.windowInfoCalls++; return info; }},
        document: {}, window: {innerWidth: width, innerHeight: height, devicePixelRatio: dpr},
        _emscripten_webgl_get_current_context() { stats.glUpdateRequests++; return 1; },
        GL: {getContext() { return {}; }},
    };
    vm.runInNewContext(code, context);
    return {canvas, context, screen: context.GodotDisplayScreen, info, stats};
}
const cases = [[1286, 594.5, 3.2], [1280, 579, 32 / 9], [844, 390, 3], [640, 360, 1], [390, 844, 2.75]];
const results = [];
for (const variant of ['baseline', 'resize-fixed', 'canvas-1280', 'empty-baseline', 'empty-fixed']) {
    const file = path.join(output, variant, 'engine/godot.js');
    const code = screenCode(file);
    // Syntax-check the entire shipped engine, not just the isolated function.
    new vm.Script(fs.readFileSync(file, 'utf8'));
    checks++;
    for (const [width, height, dpr] of cases) {
        const f = fixture(code, width, height, dpr);
        for (let frame = 0; frame < 120; frame++) f.screen.updateSize();
        const fixed = variant !== 'baseline' && variant !== 'empty-baseline';
        const fractional = !Number.isInteger(width * dpr) || !Number.isInteger(height * dpr);
        check(f.stats.glUpdateRequests === (!fixed && fractional ? 120 : 1), variant + ' stable resize count');
        check(f.context.GameGlobal.buffsoloDiagnostic.sizeChecks === 120, 'real update calls counted');
        check(f.context.GameGlobal.buffsoloDiagnostic.resizeRequests === f.stats.glUpdateRequests, 'resize result counter');
        check(Math.abs(parseFloat(f.canvas.style.width) - width) < 1e-8 && Math.abs(parseFloat(f.canvas.style.height) - height) < 1e-8, 'CSS/touch rect preserved');
        if (variant === 'canvas-1280') {
            check(Math.max(f.canvas.width, f.canvas.height) <= 1280 && Math.min(f.canvas.width, f.canvas.height) <= 720, 'physical buffer budget');
            check(f.canvas.width <= width * dpr && f.canvas.height <= height * dpr, 'never upscale low-resolution devices');
        } else {
            check(f.canvas.width === Math.floor(width * dpr) && f.canvas.height === Math.floor(height * dpr), 'native buffer unchanged');
        }
        results.push({variant, window: [width, height], dpr, canvas: [f.canvas.width, f.canvas.height],
            sizeChecks: 120, resizeRequests: f.stats.glUpdateRequests, canvasWrites: f.stats.writes, windowInfoCalls: f.stats.windowInfoCalls});
        if (fixed) {
            const before = f.stats.glUpdateRequests;
            [f.info.windowWidth, f.info.windowHeight] = [height, width];
            for (let frame = 0; frame < 120; frame++) f.screen.updateSize();
            check(f.stats.glUpdateRequests === before + 1, 'rotation resizes once, then stabilizes');
        }
    }
    // Manual canvas ownership must remain untouched for resize policy 0.
    const manual = fixture(code, 844, 390, 3, 0);
    manual.canvas.width = 500; manual.canvas.height = 250;
    manual.screen.updateSize(); manual.screen.updateSize();
    check(manual.stats.glUpdateRequests === 1 && manual.canvas.width === 500, 'manual policy remains stable');
}
// Loader and runtime must use the same cap while retaining CSS and real DPR.
for (const [width, height, dpr] of cases) {
    const f = fixture(screenCode(path.join(output, 'canvas-1280/engine/godot.js')), width, height, dpr);
    f.context.window.addEventListener = () => {};
    vm.runInNewContext(fs.readFileSync(path.join(output, 'canvas-1280/godot-loader.js'), 'utf8'), f.context);
    const loader = Object.create(f.context.GameGlobal.GodotLoader.prototype);
    Object.assign(loader, {onScreenCanvas: f.canvas, offScreenCanvas: {}, render() {}, gl: null});
    loader.resizeCanvases();
    const initial = [f.canvas.width, f.canvas.height];
    f.screen.updateSize();
    check(initial[0] === f.canvas.width && initial[1] === f.canvas.height, 'loader/runtime buffer agreement');
    check(f.canvas.width === loader.offScreenCanvas.width && f.canvas.height === loader.offScreenCanvas.height, 'loading canvas capped too');
    check(f.context.window.devicePixelRatio === dpr, 'real DPR is not spoofed');
}
// Run the actual engine input mapping against the unchanged CSS coordinate system.
const engine = fs.readFileSync(path.join(output, 'canvas-1280/engine/godot.js'), 'utf8');
check(engine.includes('function _godot_js_display_size_update(){return 0}'), 'template disables the normal per-frame update: do not infer real call frequency from this harness');
const inputStart = engine.indexOf('computePosition:function(');
const inputEnd = engine.indexOf(',onKeyEvent:', inputStart);
const compute = engine.slice(inputStart, inputEnd);
const input = fixture(screenCode(path.join(output, 'canvas-1280/engine/godot.js')), 1286, 594.5, 3.2);
input.screen.updateSize();
vm.runInNewContext('var input = {' + compute + '};', input.context);
for (const fraction of [0, 0.25, 0.5, 1]) {
    const mapped = input.context.input.computePosition({clientX: 1286 * fraction, clientY: 594.5 * fraction}, {x: 0, y: 0, width: 1286, height: 594.5});
    check(Math.abs(mapped[0] - input.canvas.width * fraction) < 1e-8 && Math.abs(mapped[1] - input.canvas.height * fraction) < 1e-8, 'touch positions map proportionally');
}
fs.writeFileSync(path.join(output, 'resize-regression.json'), JSON.stringify({checks, results}, null, 2));
console.log(`WeChat resize regression: ${checks} checks passed`);
console.table(results.filter(r => r.window[0] === 1286).map(r => ({variant: r.variant, canvas: r.canvas.join('x'), manualCalls: r.sizeChecks, resizeDecisions: r.resizeRequests})));
