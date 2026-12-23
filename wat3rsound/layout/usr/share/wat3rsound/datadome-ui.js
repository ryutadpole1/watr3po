(function () {
    var old = document.getElementById('wsc-check');
    if (old && old.parentNode) old.parentNode.removeChild(old);

    var html = document.documentElement.innerHTML;
    var match = html.match(/captchaAudioChallengePath\s*:\s*['"]([^'"]+)['"]/);
    var audio = match ? match[1].replace(/&amp;/g, '&') : '';

    var box = document.createElement('div');
    box.id = 'wsc-check';
    box.style.cssText = 'position:fixed;left:0;top:0;right:0;bottom:0;z-index:2147483647;background:#fff;color:#111;padding:18px;overflow:auto;-webkit-overflow-scrolling:touch;font-family:Helvetica,Arial,sans-serif;';
    box.innerHTML =
        '<h2 style="font-size:22px;margin:0 0 10px;">SoundCloud check</h2>' +
        '<p style="font-size:15px;line-height:1.4;margin:0 0 10px;">Tap play, listen to the six digits, then type them below.</p>' +
        (audio
            ? '<audio id="wsc-audio" src="' + audio + '" controls preload="auto" style="display:block;width:100%;margin:10px 0;"></audio>'
            : '<p style="font-size:15px;color:#b00000;">Audio challenge was not found. Tap Reload check.</p>') +
        '<input id="wsc-code" type="tel" maxlength="6" placeholder="6 digits" style="display:block;width:100%;box-sizing:border-box;font-size:30px;padding:10px;border:1px solid #999;border-radius:6px;margin:10px 0;text-align:center;" />' +
        '<button id="wsc-verify" style="display:block;width:100%;font-size:18px;padding:12px;margin:6px 0;border:0;border-radius:6px;background:#ff5500;color:#fff;">Verify</button>' +
        '<button id="wsc-reload" style="display:block;width:100%;font-size:16px;padding:10px;margin:6px 0;border:1px solid #777;border-radius:6px;background:#eee;color:#111;">Reload check</button>' +
        '<p id="wsc-status" style="font-size:14px;color:#555;min-height:20px;"></p>';
    document.body.appendChild(box);

    function status(text, bad) {
        var el = document.getElementById('wsc-status');
        if (el) {
            el.style.color = bad ? '#b00000' : '#555';
            el.innerHTML = text;
        }
    }

    document.getElementById('wsc-reload').onclick = function () {
        location.reload();
    };

    document.getElementById('wsc-verify').onclick = function () {
        var input = document.getElementById('wsc-code');
        var code = (input.value || '').replace(/[^0-9]/g, '');
        if (code.length !== 6) {
            status('Enter all six digits.', true);
            return;
        }
        if (typeof window.captchaCallback !== 'function') {
            status('The check is still loading. Wait a moment, then try again.', true);
            return;
        }
        window.captchaResponse = code;
        status('Checking...');
        try {
            window.captchaCallback();
        } catch (e) {
            status('Check failed: ' + e.message, true);
            return;
        }
        setTimeout(function () {
            var el = document.getElementById('wsc-status');
            if (el && el.innerHTML === 'Checking...')
                status('Still checking. If nothing happens, tap Reload check.', true);
        }, 15000);
    };

    window.addEventListener('message', function (e) {
        try {
            var data = JSON.parse(e.data);
            if (data && data.cookie)
                window.location.href = 'wscdatadome://solved?cookie=' + encodeURIComponent(data.cookie);
        } catch (err) {}
    }, false);

    if (audio) {
        try { document.getElementById('wsc-audio').load(); } catch (e) {}
    }
})();
