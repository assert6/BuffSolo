// Report the actual context once after Godot starts; no per-frame instrumentation.
(function () {
    const startedAt = Date.now();
    function reportWhenReady() {
        const loader = GameGlobal.godotLoader;
        const sdk = GameGlobal.GODOTSDK;
        if (!loader || !sdk || !sdk.engine || !sdk.engine.rtenv ||
            loader.currentText !== loader.config.textConfig.completeText) {
            if (Date.now() - startedAt < 60000) {
                setTimeout(reportWhenReady, 500);
            } else {
                console.warn('[BuffSolo rendering] Engine startup not confirmed within 60s.');
            }
            return;
        }
        const supported = !!(wx.env && wx.env.isSupportEmscriptenGLX);
        const context = loader.gl;
        const pinned = GameGlobal.__godotMinigameWXGLXEnabled;
        const mode = context && pinned === !!context.emscriptenGLX
            ? (pinned ? 'wxglx' : 'webgl2') : 'unconfirmed';
        const canvas = loader.onScreenCanvas;
        GameGlobal.buffsoloRendering = {
            requested: 'wxglx', supported: supported, actual: mode,
            canvasWidth: canvas ? canvas.width : null,
            canvasHeight: canvas ? canvas.height : null
        };
        console.info('[BuffSolo rendering]', JSON.stringify(GameGlobal.buffsoloRendering));
        if (typeof wx.showToast === 'function') {
            wx.showToast({
                title: mode === 'wxglx' ? 'WXGLX 已启用' :
                    (mode === 'webgl2' ? '已回退 WebGL2' : '渲染模式未确认'),
                icon: 'none', duration: 4000
            });
        }
    }
    setTimeout(reportWhenReady, 500);
})();
