// The page's own machinery: the room's light, the two languages, the two
// vitrines talking to each other, and the small conveniences around them.

(() => {
  const THEME_KEY = "moonpane_theme";
  const TZ_KEY = "moonpane_timezone";
  const LANG_KEY = "moonpane_language";
  const root = document.documentElement;

  const atTop = () => root.classList.toggle("at-top", window.scrollY <= 2);
  addEventListener("scroll", atTop, { passive: true });
  atTop();

  function detectLang() {
    const saved = sessionStorage.getItem(LANG_KEY);
    if (saved === "zh" || saved === "en") return saved;
    const first = String(
      (navigator.languages && navigator.languages[0]) || navigator.language || ""
    ).toLowerCase();
    if (first.startsWith("zh")) return "zh";
    return "en";
  }

  function browserZone() {
    try {
      return Intl.DateTimeFormat().resolvedOptions().timeZone || "UTC";
    } catch (_) {
      return "UTC";
    }
  }

  function hourIn(zone) {
    try {
      const parts = new Intl.DateTimeFormat("en-GB", {
        hour: "numeric",
        hour12: false,
        timeZone: zone,
      }).formatToParts(new Date());
      const hour = parts.find((part) => part.type === "hour");
      return hour ? Number(hour.value) % 24 : new Date().getHours();
    } catch (_) {
      return new Date().getHours();
    }
  }

  function resolve(mode, zone) {
    if (mode === "light" || mode === "dark") return mode;
    if (mode === "scheduled") return hourIn(zone) >= 7 && hourIn(zone) < 19 ? "light" : "dark";
    return matchMedia("(prefers-color-scheme: dark)").matches ? "dark" : "light";
  }

  function paintTheme(mode, persist = true) {
    const zone = sessionStorage.getItem(TZ_KEY) || browserZone();
    if (persist) sessionStorage.setItem(THEME_KEY, mode);
    const lit = resolve(mode, zone);
    root.dataset.themeMode = mode;
    root.dataset.resolvedTheme = lit;
    document.querySelectorAll("[data-theme-opt]").forEach((option) => {
      option.setAttribute("aria-pressed", option.dataset.themeOpt === mode ? "true" : "false");
    });
    const label = document.getElementById("glaze-mode-label");
    if (label) {
      const words = {
        system: ["Room", "随室"],
        light: ["Day", "日光"],
        dark: ["Night", "夜灯"],
        scheduled: ["Clock", "按时"],
      };
      label.textContent = (words[mode] || words.system)[root.dataset.lang === "zh" ? 1 : 0];
    }
    if (typeof window.onPorcelainTheme === "function") window.onPorcelainTheme(lit === "dark");
    frames().forEach((frame) => post(frame, { type: "moonpane-theme", dark: lit === "dark" }));
  }

  function paintLang(lang, persist = true) {
    if (persist) sessionStorage.setItem(LANG_KEY, lang);
    root.dataset.lang = lang;
    root.lang = lang === "zh" ? "zh-CN" : "en";
    document.querySelectorAll("[data-en][data-zh]").forEach((node) => {
      node.textContent = lang === "zh" ? node.dataset.zh : node.dataset.en;
    });
    document.querySelectorAll("[data-placeholder-en][data-placeholder-zh]").forEach((node) => {
      node.setAttribute(
        "placeholder",
        lang === "zh" ? node.dataset.placeholderZh : node.dataset.placeholderEn
      );
    });
    const button = document.getElementById("lang-toggle");
    if (button) button.textContent = lang === "zh" ? "EN" : "中文";
    const search = document.getElementById("catalogue-search");
    if (search) {
      search.setAttribute(
        "aria-label",
        lang === "zh" ? "按名称筛选声明" : "Filter declarations by name"
      );
    }
    paintTheme(root.dataset.themeMode || "system", false);
  }

  function frames() {
    return ["frame-html", "frame-canvas"]
      .map((id) => document.getElementById(id))
      .filter(Boolean);
  }

  function post(frame, message) {
    if (frame && frame.contentWindow) frame.contentWindow.postMessage(message, "*");
  }

  function withSheetTheme(state) {
    const dark = root.dataset.resolvedTheme === "dark" ? "1" : "0";
    if (/(^|&)theme=[01](&|$)/.test(state)) return state.replace(/(^|&)theme=[01](&|$)/, `$1theme=${dark}$2`);
    return `${state}&theme=${dark}`;
  }

  function other(back) {
    return document.getElementById(back === "html" ? "frame-canvas" : "frame-html");
  }

  // Both vitrines run the same program from the same starting state. Whatever
  // one of them changes is copied to the other, so the pair behaves as one
  // interface seen through two media rather than as two demonstrations.
  function mirror() {
    const html = document.getElementById("frame-html");
    const canvas = document.getElementById("frame-canvas");
    if (!html || !canvas) return;

    const dark = root.dataset.resolvedTheme === "dark" ? "1" : "0";
    html.src = `./vitrine-frame.html?backend=html&dark=${dark}`;
    canvas.src = `./vitrine-frame.html?backend=canvas&dark=${dark}`;

    window.addEventListener("message", (event) => {
      const data = event.data;
      if (!data || typeof data !== "object") return;
      if (data.type === "moonpane-state") {
        const twin = other(data.back);
        // The theme is not part of what the two surfaces mirror: it is the
        // light of the sheet, and a state copied across can still carry the
        // sender's older light, which would drag the twin back.
        if (twin) post(twin, { type: "moonpane-apply", state: withSheetTheme(data.state) });
      } else if (data.type === "moonpane-count") {
        countNodes();
      } else if (data.type === "moonpane-dpr") {
        const pill = document.getElementById("canvas-dpr-pill");
        if (pill) pill.textContent = `Canvas2D · ${Number(data.dpr).toFixed(1)}x`;
        const note = document.getElementById("canvas-note");
        if (note) note.textContent = `${Number(data.dpr).toFixed(2)} dpr`;
      } else if (data.type === "moonpane-theme-pick") {
        // The visitor reached for the Dark or Light control inside one of the
        // surfaces. The sheet follows it, and the other surface follows the
        // sheet, so all three are lit the same way.
        const now = root.dataset.resolvedTheme === "dark";
        if (Boolean(data.dark) !== now) paintTheme(data.dark ? "dark" : "light", true);
      } else if (data.type === "moonpane-ready") {
        post(event.source === html.contentWindow ? html : canvas, {
          type: "moonpane-theme",
          dark: root.dataset.resolvedTheme === "dark",
        });
      }
    });

    window.onPorcelainTheme = (isDark) => {
      [html, canvas].forEach((frame) => post(frame, { type: "moonpane-theme", dark: isDark }));
    };

    // The element surface is same-origin, so the count is read from the
    // document itself rather than round-tripped through it.
    const countNodes = () => {
      const pill = document.getElementById("dom-node-pill");
      if (!pill) return;
      try {
        const root = html.contentDocument && html.contentDocument.getElementById("moonegui");
        if (root) pill.textContent = `${root.querySelectorAll("*").length} nodes`;
      } catch (_) {}
    };
    setInterval(countNodes, 600);
    countNodes();
  }

  // The lamp: four states of light and the clock's own zone.
  function wireLamp() {
    const trigger = document.getElementById("glaze-trigger");
    const popover = document.getElementById("glaze-popover");
    if (!trigger || !popover) return;

    trigger.addEventListener("click", (event) => {
      event.stopPropagation();
      const open = !popover.classList.contains("is-open");
      popover.classList.toggle("is-open", open);
      trigger.setAttribute("aria-expanded", open ? "true" : "false");
    });
    document.addEventListener("click", (event) => {
      if (!popover.contains(event.target) && event.target !== trigger) {
        popover.classList.remove("is-open");
        trigger.setAttribute("aria-expanded", "false");
      }
    });
    document.addEventListener("keydown", (event) => {
      if (event.key === "Escape") {
        popover.classList.remove("is-open");
        trigger.setAttribute("aria-expanded", "false");
      }
    });

    const picker = document.getElementById("tz-picker");
    if (picker) {
      const here = sessionStorage.getItem(TZ_KEY) || browserZone();
      const zones = [here, "UTC", "Asia/Shanghai", "Asia/Tokyo", "Europe/London", "America/New_York"]
        .filter((zone, index, all) => zone && all.indexOf(zone) === index);
      picker.innerHTML = zones.map((zone) => `<option value="${zone}">${zone}</option>`).join("");
      picker.value = here;
      picker.addEventListener("change", () => {
        sessionStorage.setItem(TZ_KEY, picker.value);
        paintTheme(root.dataset.themeMode || "system", false);
      });
    }
  }

  function wireCopy() {
    document.querySelectorAll("[data-copy]").forEach((button) => {
      button.addEventListener("click", async () => {
        const source = document.querySelector(button.dataset.copy);
        if (!source) return;
        try {
          await navigator.clipboard.writeText(source.textContent.trim());
          const before = button.textContent;
          button.textContent = root.dataset.lang === "zh" ? "已复制" : "Copied";
          setTimeout(() => (button.textContent = before), 1300);
        } catch (_) {}
      });
    });
  }

  function wireSearch() {
    const input = document.getElementById("catalogue-search");
    if (!input) return;
    input.addEventListener("input", () => {
      const needle = input.value.trim().toLowerCase();
      document.querySelectorAll(".cabinet[data-pkg]").forEach((cabinet) => {
        let shown = 0;
        cabinet.querySelectorAll(".decl-row").forEach((row) => {
          const hit = !needle || row.textContent.toLowerCase().includes(needle);
          row.style.display = hit ? "" : "none";
          if (hit) shown += 1;
        });
        cabinet.style.display = shown ? "" : "none";
      });
    });
  }

  function wireSpine() {
    const links = Array.from(document.querySelectorAll(".groove a[href^='#']"));
    if (!links.length) return;
    const targets = links
      .map((link) => document.getElementById(link.getAttribute("href").slice(1)))
      .filter(Boolean);
    if (!targets.length) return;
    const mark = () => {
      let at = targets[0];
      targets.forEach((target) => {
        if (target.getBoundingClientRect().top <= 140) at = target;
      });
      links.forEach((link) =>
        link.classList.toggle("is-here", link.getAttribute("href") === `#${at.id}`)
      );
    };
    addEventListener("scroll", mark, { passive: true });
    mark();
  }

  function boot() {
    const params = new URLSearchParams(location.search);
    const mode = params.get("theme") || sessionStorage.getItem(THEME_KEY) || "system";
    const lang = params.get("lang") || detectLang();
    root.dataset.themeMode = mode;
    root.dataset.resolvedTheme = resolve(mode, sessionStorage.getItem(TZ_KEY) || browserZone());
    root.dataset.lang = lang;
    root.lang = lang === "zh" ? "zh-CN" : "en";

    document.addEventListener("DOMContentLoaded", () => {
      wireLamp();
      wireCopy();
      wireSearch();
      wireSpine();
      mirror();
      document.querySelectorAll("[data-theme-opt]").forEach((option) => {
        option.addEventListener("click", () => paintTheme(option.dataset.themeOpt, true));
      });
      const button = document.getElementById("lang-toggle");
      if (button) {
        button.addEventListener("click", () =>
          paintLang(root.dataset.lang === "zh" ? "en" : "zh", true)
        );
      }
      if (matchMedia) {
        matchMedia("(prefers-color-scheme: dark)").addEventListener("change", () => {
          if ((root.dataset.themeMode || "system") === "system") paintTheme("system", false);
        });
      }
      paintLang(lang, false);
      paintTheme(mode, false);
      setInterval(() => {
        if ((root.dataset.themeMode || "system") === "scheduled") paintTheme("scheduled", false);
      }, 60000);
    });
  }

  // The page is an object, not a manuscript: nothing outside a code block or a
  // field can be dragged away or swept up by a page-wide select-all.
  document.addEventListener("dragstart", (event) => {
    if (!(event.target && event.target.closest && event.target.closest("[draggable='true']"))) {
      event.preventDefault();
    }
  });

  document.addEventListener("keydown", (event) => {
    if ((event.ctrlKey || event.metaKey) && !event.altKey && !event.shiftKey && String(event.key).toLowerCase() === "a") {
      const target = event.target;
      if (target && (target.tagName === "INPUT" || target.tagName === "TEXTAREA" || target.isContentEditable)) return;
      const selection = window.getSelection && window.getSelection();
      const anchor = selection && selection.anchorNode
        ? (selection.anchorNode.nodeType === 1 ? selection.anchorNode : selection.anchorNode.parentElement)
        : null;
      const block = anchor && anchor.closest ? anchor.closest("pre") : null;
      if (block && selection && !selection.isCollapsed) {
        event.preventDefault();
        const range = document.createRange();
        range.selectNodeContents(block);
        selection.removeAllRanges();
        selection.addRange(range);
        return;
      }
      event.preventDefault();
    }
  });

  boot();
})();
