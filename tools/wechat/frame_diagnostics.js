// Identical lightweight observation in every comparison build. No gameplay changes.
(function () {
    const config = GameGlobal.buffsoloDiagnosticConfig;
    const data = GameGlobal.buffsoloDiagnostic = {
        variant: config.variant, sizeChecks: 0, resizeRequests: 0,
        samples: [], deviceVerified: false,
    };
    let hidden = false;
    let invalid = false;
    let stopped = false;
    let previous = 0;
    let started = 0;
    let checks = 0;
    let resizes = 0;
    let intervals = [];
    const percentile = (values, p) => values[Math.min(values.length - 1, Math.ceil(values.length * p) - 1)];
    function dimensions() {
        const loader = GameGlobal.godotLoader;
        const canvas = loader && loader.onScreenCanvas;
        const gl = loader && loader.gl;
        return {
            window: wx.getWindowInfo(),
            canvas: canvas ? [canvas.width, canvas.height] : null,
            drawingBuffer: gl ? [gl.drawingBufferWidth, gl.drawingBufferHeight] : null,
            contextAttributes: gl && gl.getContextAttributes ? gl.getContextAttributes() : null,
            actualRendering: GameGlobal.__godotMinigameWXGLXEnabled ? 'wxglx' : 'webgl2',
        };
    }
    data.export = function () {
        // Export is explicit: disk I/O is outside a measurement window.
        stopped = true;
        const path = wx.env.USER_DATA_PATH + '/buffsolo-' + config.variant + '.json';
        wx.getFileSystemManager().writeFileSync(path, JSON.stringify(data, null, 2), 'utf8');
        console.info('[BuffSolo diagnostic file]', path);
        return path;
    };
    if (wx.onHide) wx.onHide(() => { hidden = true; invalid = true; });
    if (wx.onShow) wx.onShow(() => { hidden = false; previous = 0; invalid = true; });
    function frame() {
        if (stopped) return;
        const now = Date.now(); // Template performance.now uses seconds; don't use it here.
        if (!hidden && previous) intervals.push(now - previous);
        previous = hidden ? 0 : now;
        if (now - started >= 10000 && intervals.length) {
            const sorted = intervals.slice().sort((a, b) => a - b);
            const elapsed = sorted.reduce((sum, value) => sum + value, 0);
            const sample = Object.assign({
                timestamp: new Date().toISOString(), visibleThroughout: !invalid,
                rafFps: intervals.length * 1000 / elapsed,
                frameMsP50: percentile(sorted, 0.5), frameMsP95: percentile(sorted, 0.95),
                sizeChecks: data.sizeChecks - checks,
                resizeRequests: data.resizeRequests - resizes,
            }, dimensions());
            data.samples.push(sample);
            console.info('[BuffSolo diagnostic]', JSON.stringify({ variant: config.variant, ...sample }));
            started = Date.now(); previous = 0; intervals = []; invalid = hidden;
            checks = data.sizeChecks; resizes = data.resizeRequests;
            if (data.samples.length >= 18) { stopped = true; return; }
        }
        requestAnimationFrame(frame);
    }
    const deadline = Date.now() + 90000;
    function waitForEngine() {
        const loader = GameGlobal.godotLoader;
        if (!loader || loader.currentText !== loader.config.textConfig.completeText) {
            if (Date.now() < deadline) setTimeout(waitForEngine, 500);
            else console.warn('[BuffSolo diagnostic] Engine startup not confirmed.');
            return;
        }
        data.startup = dimensions();
        console.info('[BuffSolo diagnostic startup]', config.variant, JSON.stringify(data.startup));
        if (wx.showToast) wx.showToast({title: config.variant, icon: 'none', duration: 2500});
        // Exclude startup and the toast from steady-state samples.
        setTimeout(() => {
            started = Date.now(); checks = data.sizeChecks; resizes = data.resizeRequests;
            requestAnimationFrame(frame);
        }, 3000);
    }
    setTimeout(waitForEngine, 500);
})();
