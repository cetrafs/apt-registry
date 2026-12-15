// The copy button and the theme toggle of the cetrafs website
// (cetrafs/cetrafs.github.io, themes/cetrafs). The theme choice lives in
// the same cf-theme cookie, path=/, so it is shared with cetrafs.com.
(function () {
  var COPY_ICON = '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><rect x="9" y="9" width="12" height="12" rx="2"/><path d="M5 15H4a2 2 0 01-2-2V4a2 2 0 012-2h9a2 2 0 012 2v1"/></svg>';
  var CHECK_ICON = '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M20 6L9 17l-5-5"/></svg>';

  // navigator.clipboard needs a secure context; fall back to a selection.
  function copy(text) {
    if (navigator.clipboard && window.isSecureContext) return navigator.clipboard.writeText(text);
    return new Promise(function (resolve, reject) {
      var ta = document.createElement("textarea");
      ta.value = text; ta.setAttribute("readonly", ""); ta.style.position = "fixed"; ta.style.opacity = "0";
      document.body.appendChild(ta); ta.select();
      try { document.execCommand("copy") ? resolve() : reject(); } catch (e) { reject(e); }
      document.body.removeChild(ta);
    });
  }

  document.querySelectorAll(".content pre").forEach(function (pre) {
    // The button goes on a frame around the pre, not inside it: inside,
    // it scrolls away with a long line and sits on top of the text.
    var frame = document.createElement("div");
    frame.className = "codeblock" + (pre.classList.contains("quick") ? " quick" : "");
    pre.parentNode.insertBefore(frame, pre);
    frame.appendChild(pre);
    var btn = document.createElement("button");
    btn.type = "button";
    btn.className = "code-copy-btn";
    btn.innerHTML = COPY_ICON + "<span>Copy</span>";
    btn.addEventListener("click", function () {
      var code = pre.querySelector("code") || pre;
      copy(code.textContent.replace(/\s+$/, "") + "\n").then(function () {
        btn.innerHTML = CHECK_ICON + "<span>Copied</span>";
        btn.classList.add("copied");
        setTimeout(function () {
          btn.innerHTML = COPY_ICON + "<span>" + (btn.dataset.label || "Copy") + "</span>";
          btn.classList.remove("copied");
        }, 1800);
      });
    });
    btn.setAttribute("aria-label", pre.classList.contains("quick") ? "Copy all commands" : "Copy command");
    if (pre.classList.contains("quick")) btn.dataset.label = "Copy all";
    var label = btn.dataset.label || "Copy";
    btn.innerHTML = COPY_ICON + "<span>" + label + "</span>";
    frame.appendChild(btn);
  });

  var ORDER = ["auto", "light", "dark"];
  var LABELS = { auto: "Auto", light: "Light", dark: "Dark" };
  var tbtn = document.getElementById("theme-toggle");
  if (!tbtn) return;
  function applyLabel(theme) {
    var label = "Theme: " + (LABELS[theme] || "Auto") + " (click to change)";
    tbtn.setAttribute("aria-label", label);
    tbtn.setAttribute("title", label);
  }
  applyLabel(document.documentElement.getAttribute("data-theme") || "auto");
  tbtn.addEventListener("click", function () {
    var current = document.documentElement.getAttribute("data-theme") || "auto";
    var next = ORDER[(ORDER.indexOf(current) + 1) % ORDER.length];
    document.documentElement.setAttribute("data-theme", next);
    var expires = new Date(Date.now() + 365 * 864e5).toUTCString();
    document.cookie = "cf-theme=" + encodeURIComponent(next) + "; expires=" + expires + "; path=/; SameSite=Lax";
    applyLabel(next);
  });
})();
