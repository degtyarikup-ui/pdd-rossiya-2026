// What the pointer does in the view: the tools of the toolbar (select, hand, road, junctions, markings,
// lawns, participants, lights, answers, props and the brush), their options and the visual construction palette.
const Tools = (() => {
  const $ = (s) => document.querySelector(s);
  const { esc, ic, r3 } = App;
  const LIST = [
    { id: "select", key: "V", title: "Выбор", icon: "cursor" },
    { id: "hand", key: "H", title: "Рука", icon: "hand" },
    { id: "road", key: "R", title: "Дорога", icon: "road" },
    { id: "pocket", key: "K", title: "Дорожный карман", icon: "parked" },
    { id: "preset", key: "", title: "Готовые локации", icon: "shop" },
    { id: "junction", key: "J", title: "Готовые перекрёстки", icon: "junction" },
    { id: "marking", key: "M", title: "Разметка", icon: "marking" },
    { id: "track", key: "T", title: "Рельсы", icon: "rails" },
    { id: "lawn", key: "G", title: "Газон вместо тротуара", icon: "lawn" },
    { id: "actor", key: "C", title: "Машины и люди", icon: "car" },
    { id: "light", key: "L", title: "Светофор", icon: "light" },
    { id: "sign", key: "N", title: "Знак", icon: "flag" },
    { id: "officer", key: "U", title: "Регулировщик", icon: "person" },
    { id: "answer", key: "A", title: "Ответы, линии и буквы", icon: "route" },
    { id: "prop", key: "O", title: "Объект", icon: "tree" },
    { id: "brush", key: "B", title: "Кисть окружения", icon: "brush" },
  ];
  const opts = { preset:"fuel_station", pocketSide:"right", sign: "2.4", roadKind: "street", railType: "tram", mark: "dashed", markDirection: "straight", actorType: "car", prop: "trees/round_0", brushMode: "forest", brushScale: 1, brushYaw: 0, brushSpacing: 1, brushVariation: 0, tram: false, answerMode: "answer", answerLetter: null, answerArrowhead: true, annotationStyle: "line" };
  const GROUPS = [
    { title: "Дорога", tools: ["road", "pocket", "junction", "track"] },
    { title: "Разметка", tools: ["marking"] },
    { title: "Транспорт", tools: ["actor", "officer"] },
    { title: "Знаки", tools: ["sign", "light"] },
    { title: "Окружение", tools: ["prop", "preset", "brush", "lawn"] },
    { title: "Ответы", tools: ["answer"] },
  ];
  const TAB_NAMES = { pocket:"Карманы", preset:"Локации", road: "Улицы", junction: "Перекрёстки", track: "Рельсы", actor: "Участники", officer: "Регулировщик", sign: "Знаки", light: "Светофоры", prop: "Объекты", brush: "Кисть", lawn: "Газон" };
  const definition = id => LIST.find(t => t.id === id);
  const groupOf = id => GROUPS.find(g => g.tools.includes(id));
  let tool = "select", drag = null, draft = null, placeYaw = null, hoverRef = null, lastWorld = null, pointerInView = false;
  let shelfOpen = true;
  const lastGroupTool = new Map();

  const S = () => App.state.S;
  const allowed = id => S()?.id !== "mini_regulator" || !["actor","light","sign","track","answer","annotation","officer"].includes(id);
  const snapGrid = (v, e) => (e && e.alt ? v : Math.round(v * 2) / 2);   // half a metre: neat, and ⌥ for free

  // Only the category row stays on the map. Each category remembers its last tool.
  function renderBar() {
    if (draft?.owner && draft.owner !== S()) {
      // History replaces S. Keep the drawing anchor on the end of the restored segment.
      const snapshot = tool === "road" && draft.owner.id === S()?.id ? JSON.stringify(S()) : null;
      const step = draft.roadSteps?.findIndex(entry => entry.snapshot === snapshot) ?? -1;
      if (step < 0) finishDraft(true);
      else {
        draft.points = draft.roadSteps.slice(0, step + 1).map(entry => entry.point);
        draft.owner = S();
        Scene3D.setDraft({kind: "road", points: [draft.points.at(-1)], width: Layout.widthOf({kind: opts.roadKind})});
      }
    }
    const bar = $("#toolbar"), focused = document.activeElement?.dataset?.tool;
    const nav = (id, label, group) => {
      const t = definition(id), active = group ? group.tools.includes(tool) : tool === id;
      const target = group && lastGroupTool.get(group);
      return `<button data-tool="${target && allowed(target) ? target : id}" class="${active ? "on" : ""} ${group ? "dock-category" : "dock-pointer"}" aria-pressed="${active}"
        aria-label="${esc(t.title)} (${t.key})" title="${esc(group?.title || t.title)} · ${t.key}" ${group ? `aria-controls="popover" aria-expanded="${active && shelfOpen}"` : ""}>${ic(t.icon)}${group ? `<span class="tool-label">${label}</span>` : ""}</button>`;
    };
    bar.innerHTML = nav("select") + nav("hand") + '<span class="tsep"></span>' +
      GROUPS.filter(g => allowed(g.tools[0])).map(g => nav(g.tools[0], g.title, g)).join("");
    if (focused) bar.querySelector(`[data-tool="${focused}"]`)?.focus({preventScroll: true});
    renderPopover();
    App.updateWorkspaceStatus?.();
    if (tool === "answer" && opts.answerMode === "letter" && !opts.pathFor && !opts.answerRoute) {
      if (pointerInView && lastWorld) answer.move({world:lastWorld});
      else Scene3D.setDraft(null);
    }
  }

  function set(id, { keepLibrary = false } = {}) {
    if (id === "annotation") { opts.answerMode = "annotation"; id = "answer"; }
    if (!allowed(id)) return App.toast("В мини-игре редактируются дороги, разметка и окружение");
    if (!definition(id)) return;
    if (drag) {
      if (drag.kind === "brush") App.endDrag({ rebuild: false });
      else App.cancelDrag();
      drag = null; clearEditPreview();
    }
    finishDraft(true);
    tool = id;
    shelfOpen = true;
    if (groupOf(tool)) lastGroupTool.set(groupOf(tool), tool);
    opts.pathFor = null;
    opts.answerRoute = null;
    placeYaw = null;
    Scene3D.setGhost(null);
    Scene3D.setBrushPreview?.(null);
    $("#view").dataset.tool = id;
    $("#view").style.cursor = "";
    Scene3D.setPanTool(id === "hand");
    Scene3D.setPlanHandles(["select", "road"].includes(id));
    const libraryCategory = { preset:"decor", prop: "decor", brush: "decor", actor: "traffic", officer: "traffic", light: "traffic", sign: "signs" }[id];
    if (libraryCategory && !keepLibrary) {
      if (App.setLibraryCategory) App.setLibraryCategory(libraryCategory, {open: false});
      else if (App.state.ltab !== "library") App.setLeftTab?.("library");
    }
    renderBar();
  }
  const current = () => tool;

  function tile(key, value, label, picture, selected = false, title = label) {
    return `<button class="asset-tile ${selected ? "on" : ""}" data-${key}="${esc(value)}" aria-label="${esc(title)}"
      aria-pressed="${selected}" title="${esc(title)}"><span class="asset-picture">${picture}</span><span class="asset-name">${esc(label)}</span></button>`;
  }

  // Axonometric cross sections follow the actual lane count and carriageway width.
  function roadPicture(kind) {
    const { width, lanes } = Layout.KINDS[kind], half = width * .96;
    const stripe = (y, dash = "") => `<path d="M0 ${y}h62" stroke="#f0f0e8" stroke-width="1" stroke-dasharray="${dash || "none"}"/>`;
    let lines = "";
    if (kind !== "yard") {
      lines = stripe(0, kind === "street" ? "6 4" : "");
      for (let i = 1; i < lanes.length; i++) lines += stripe(half * i / lanes.length, "5 4") + stripe(-half * i / lanes.length, "5 4");
    }
    return `<svg viewBox="0 0 88 52" aria-hidden="true"><g transform="matrix(.88 -.34 .68 .48 17 36)">
      <rect x="0" y="${-half - 4}" width="62" height="${2 * half + 8}" fill="#abb8a5"/>
      <rect x="0" y="${-half - 2}" width="62" height="${2 * half + 4}" fill="#c1c6bb"/>
      <rect x="0" y="${-half}" width="62" height="${2 * half}" fill="#596367"/>${lines}</g></svg>`;
  }

  function railPicture(railway) {
    return `<svg viewBox="0 0 88 52" aria-hidden="true"><g transform="matrix(.88 -.34 .68 .48 16 36)">
      <rect x="0" y="-11" width="64" height="22" fill="${railway ? "#9b9587" : "#8c9595"}"/>
      ${railway ? '<path d="M2 0h60" stroke="#584b46" stroke-width="16" stroke-dasharray="2.5 4"/>' : ""}
      <path d="M0 -5h64M0 5h64" stroke="#4f585a" stroke-width="3"/><path d="M0 -5h64M0 5h64" stroke="#e3e3db" stroke-width="1.3"/></g></svg>`;
  }

  const libraryButton = category => `<button class="shelf-catalog" data-open-library="${category}" title="Открыть каталог">${ic("shapes")}Каталог</button>`;

  function renderPopover() {
    const pop = $("#popover"), group = groupOf(tool), cat = App.state.catalog;
    pop.hidden = !S() || !group || (!shelfOpen && !draft);
    $("#hint").hidden = true;
    if (pop.hidden) { pop.innerHTML = ""; return; }
    let html = "", extra = "", action = "";
    if (tool === "road") {
      html = Object.entries(Layout.KINDS).map(([k,v]) => tile("road", k, v.title, roadPicture(k), k === opts.roadKind, `${v.title} · ${String(v.width).replace(".", ",")} м`)).join("");
    } else if (tool === "pocket") {
      html = tile("pocket-side", "right", "Справа", RoadPocket.picture(), opts.pocketSide === "right") + tile("pocket-side", "left", "Слева", RoadPocket.picture(), opts.pocketSide === "left");
      extra = `<p class="empty-note">Кликните у края дороги. Потяните, чтобы повернуть. ⌥ — свободное размещение. Размеры — справа после установки.</p>`;
    } else if (tool === "preset") {
      html = (typeof ParkingPresets !== "undefined" ? ParkingPresets.list(cat) : []).map(p => tile("preset", p.id, p.name, Thumbs.img("prop",p.previewProp), opts.preset === p.id)).join("");
      extra = `<p class="empty-note">Кликните для установки, потяните для поворота. После установки каждый объект можно менять отдельно.</p>`;
      action = libraryButton("decor");
    } else if (tool === "track") {
      html = [["tram", "Трамвайные"], ["railway", "Железнодорожные"]].map(([k,title]) => tile("rail-type", k, title, railPicture(k === "railway"), k === opts.railType)).join("");
    } else if (tool === "junction") {
      html = tile("scene-format", "compact", "Прямая · 90 м", Layout.svg(Layout.template("straight",45),45,62), false, "Прямая сцена · 90 × 90 м")
        + Layout.TEMPLATES.map(t => tile("tpl", t.id, t.title, Layout.svg(Layout.template(t.id, S().crop || 90), S().crop || 90, 62))).join("");
    } else if (tool === "marking") {
      html = Object.entries(Catalog.MARKS).map(([k,v]) => tile("mark", k, k === "arrow" ? "Направления" : v.title, k === "bus_stop" ? BusStopMark.svg() : k === "stop_text" ? DirectionMark.svg("stop_text") : k === "arrow" ? DirectionMark.svg() : `<span class="mark-pic m-${k}"></span>`, opts.mark === k, v.title)).join("");
      if (opts.mark === "zebra") extra = '<p class="empty-note">Укажите два края перехода поперёк дороги.</p>';
      if (opts.mark === "arrow") extra = `<div class="shelf-strip direction-options">${DirectionMark.variants.map(([k,title]) => tile("mark-direction", k, title, DirectionMark.svg(k), opts.markDirection === k)).join("")}</div>`;
    } else if (tool === "answer" && !opts.pathFor && !opts.answerRoute) {
      extra = renderAnswerOptions();
    } else if (tool === "actor") {
      html = Catalog.ACTOR_ORDER.filter(k => cat?.actorTypes?.[k]).map(k => tile("actor", k, Catalog.ACTORS[k].name, Thumbs.img("actor", k), k === opts.actorType)).join("");
    } else if (tool === "brush") {
      extra = renderBrushOptions();
    } else if (tool === "prop") {
      const ids = (cat?.props || []).map(p => p.id);
      const samples = Catalog.PROP_GROUPS.map(g => ids.find(id => g.match(id))).filter(Boolean);
      const props = [...new Set([opts.prop, ...samples, ...(S().id === "mini_regulator" ? [] : ["parked"])])];
      html = props.map(id => tile("prop", id, Catalog.propName(id), Thumbs.img("prop", id), opts.prop === id)).join("");
      action = libraryButton("decor");
    } else if (tool === "sign") {
      const signs = [...new Set([opts.sign, "2.1", "2.4", "2.5", "3.1", "3.24", "5.19.1"])].filter(k => !cat?.signs || cat.signs.includes(k));
      html = signs.map(k => tile("sign", k, k, `<img src="/asset/sign/${k === "5.33" ? "5.33_plain" : k}.svg" alt="" draggable="false">`, opts.sign === k, k + " · " + Catalog.signName(k))).join("");
      action = libraryButton("signs");
    } else if (tool === "light") {
      const lights = [["std", "Обычный", "light"], ["tram", "С трамвайной секцией", "light_tram"], ["reversible", "Реверсивный", "light_reversible"]];
      html = lights.map(([k,title,id]) => tile("light-type", k, title, k === "reversible" ? '<span class="reversible-preview">× ↓</span>' : Thumbs.img("light", id), (opts.reversible ? "reversible" : opts.tram ? "tram" : "std") === k)).join("");
    }
    const tabs = group.tools.filter(allowed);
    const head = tabs.length > 1 ? tabs.map(id => `<button data-shelf-tool="${id}" class="shelf-tab ${id === tool ? "on" : ""}" aria-pressed="${id === tool}" title="${esc(definition(id).title)} · ${definition(id).key}">${ic(definition(id).icon)}${TAB_NAMES[id]}</button>`).join("") : `<b>${group.title}</b>`;
    const same = pop.dataset.tool === tool;
    const oldScroll = same ? Array.from(pop.querySelectorAll(".shelf-strip"), el => el.scrollLeft) : [];
    pop.dataset.tool = tool;
    const focused = document.activeElement;
    const choice = focused && pop.contains(focused) ? focused.getAttributeNames().find(k => k.startsWith("data-")) : null;
    const shelf = shelfOpen ? `<div class="shelf-header"><div class="shelf-tabs">${head}</div>${action}<button class="shelf-close" data-fold aria-label="Свернуть палитру" title="Свернуть палитру">${ic("x")}</button></div>
      ${html ? `<div class="shelf-strip">${html}</div>` : ""}${extra}` : "";
    pop.innerHTML = shelf + draftActions();
    if (choice) pop.querySelector(`[${choice}="${CSS.escape(focused.getAttribute(choice))}"]`)?.focus({preventScroll: true});
    pop.querySelectorAll(".shelf-strip").forEach((el, i) => el.scrollLeft = oldScroll[i] || 0);
    pop.querySelectorAll("img[data-thumb]").forEach(img => Thumbs.fill(img));
  }

  function draftActions() {
    if (!draft) return "";
    const count = draft.points.length, twoClicks = tool === "marking" && ["arrow", "stop_text", "bus_stop", "stop", "zebra"].includes(opts.mark);
    const canFinish = !twoClicks && tool !== "road" && count >= (tool === "lawn" ? 3 : 2);
    const lastRoadStep = draft.roadSteps?.[count - 2];
    const canGoBack = tool === "road" ? lastRoadStep && App.state.undo.at(-1) === lastRoadStep.snapshot : !(opts.answerRoute && count === 1);
    const undo = canGoBack ? `<button data-draw="back" title="Убрать последний ${tool === "road" ? "участок" : "узел"}" aria-label="Убрать последний ${tool === "road" ? "участок" : "узел"}">${ic("undo")}</button>` : "";
    const done = canFinish || tool === "road" && count > 1 ? `<button class="draw-done" data-draw="done">${ic("check-circle")}Готово</button>` : "";
    const cancel = tool === "road" && count > 1 ? "" : '<button data-draw="cancel">Отмена</button>';
    return `<div class="drawing-actions"><span>${ic("points")}${count}</span>${undo}${done}${cancel}</div>`;
  }

  function renderAnswerOptions() {
    const free = AnswerMark.free(S() || {routes: []});
    if (!free.includes(opts.answerLetter)) opts.answerLetter = free[0] || null;
    const mode = opts.answerMode;
    const modes = AnswerMark.modes.map(([id, title]) =>
      `<button class="answer-mode ${mode === id ? 'on' : ''}" data-answer-mode="${id}" aria-pressed="${mode === id}">
        ${AnswerMark.picture(id)}<span>${title}</span></button>`).join('');
    const letters = Catalog.LETTERS.map(l => {
      const taken = !free.includes(l), selected = opts.answerLetter === l;
      return `<button data-answer-letter="${l}" class="answer-letter ${selected ? 'on' : ''}" ${taken ? 'disabled' : ''}
        aria-label="${l}${taken ? ' — уже в сцене' : ''}" aria-pressed="${selected}" title="${taken ? 'Буква уже в сцене' : 'Ответ ' + l}">
        <span class="letter-badge sm" style="--c:${Catalog.LETTER_COLOUR[l]}">${l}</span></button>`;
    }).join('');
    const styles = mode === 'annotation'
      ? AnnotationLine.styles.map(([key,title]) => `<button class="pchip ${opts.annotationStyle === key ? 'on' : ''}"
          data-annotation-style="${key}" aria-pressed="${opts.annotationStyle === key}">${title}</button>`).join('')
      : mode === 'answer' ? [["arrow","Со стрелкой"],["line","Без стрелки"]].map(([key,title]) => {
          const selected = (opts.answerArrowhead ? 'arrow' : 'line') === key;
          return `<button class="pchip ${selected ? 'on' : ''}" data-answer-style="${key}" aria-pressed="${selected}">${title}</button>`;
        }).join('') : '';
    return `<div class="answer-options">
      <div class="answer-modes" role="group" aria-label="Что добавить">${modes}</div>
      <div class="answer-settings" ${mode === "text" ? "hidden" : ""}>
        <span class="answer-setting-label">${mode === 'text' ? '' : mode === 'annotation' ? 'Вид линии' : 'Буква'}</span>
        ${mode !== 'annotation' && mode !== 'text' ? `<div class="answer-letters" role="group" aria-label="Буква ответа">${letters}</div>` : ''}
        ${styles ? `<div class="answer-style-options">${styles}</div>` : ''}
      </div></div>`;
  }

  function renderBrushOptions() {
    const modes = EnvironmentBrush.MODES, diameter = Math.round(EnvironmentBrush.diameter(opts, App.state.catalog));
    const cards = modes.map(m => {
      const fence = m.id === "fences" || m.id === "selected" && opts.prop.startsWith("street/fence_");
      const picture = fence ? EnvironmentBrush.illustration("fences") : m.compound ? EnvironmentBrush.illustration(m.id) : Thumbs.img("prop", m.id === "selected" ? opts.prop : m.prop);
      const title = m.id === "selected" ? "Свой объект" : m.title;
      return `<button class="brush-card ${m.compound ? "location-card" : "object-card"} ${opts.brushMode === m.id ? "on" : ""}" data-brush-mode="${m.id}" aria-pressed="${opts.brushMode === m.id}" aria-label="${esc(title)}">${picture}<span>${esc(title)}</span>${m.id === "selected" ? `<small>${esc(Catalog.propName(opts.prop))}</small>` : ""}</button>`;
    }).join("");
    return `<div class="brush-toolbar"><div class="brush-presets">${cards}</div><div class="brush-settings">
      <div class="brush-setting"><span>Размер</span><div class="brush-stepper">${[[.75,"Малый"],[1,"Средний"],[1.35,"Большой"]].map(([n,label]) => `<button class="pchip ${opts.brushScale === n ? "on" : ""}" data-brush-scale="${n}" aria-label="${label} размер кисти">${label}</button>`).join("")}</div></div>
      <div class="brush-setting"><span>Поворот</span><div class="brush-stepper"><button class="pchip" data-brush-turn="-90" aria-label="Повернуть кисть на 90° влево">↶</button><span>${Math.round(opts.brushYaw * 180 / Math.PI)}°</span><button class="pchip" data-brush-turn="90" aria-label="Повернуть кисть на 90° вправо">↷</button></div></div>
      <div class="brush-setting"><span>Интервал</span><div class="brush-stepper">${[[.8,"Плотно"],[1,"Обычно"],[1.4,"Редко"]].map(([n,label]) => `<button class="pchip ${opts.brushSpacing === n ? "on" : ""}" data-brush-spacing="${n}">${label}</button>`).join("")}</div></div>
      <button class="pchip" data-brush-variation="next" aria-label="Другой вариант расположения объектов">Другой вариант</button>
      <button class="pchip" data-brush-library="true">Объект из библиотеки</button></div>
      <div class="brush-summary"><span>Ø ${diameter} м</span><span class="brush-preview-key"><span class="brush-preview-ok">● свободно</span> <span class="brush-preview-blocked">● занято</span></span></div></div>`;
  }

  function refreshBrushPreview() {
    if (tool !== "brush" || !lastWorld) return;
    brushPreview({ world: lastWorld, alt: false });
  }

  function rotateBrush(deg) {
    if (tool !== "brush") return false;
    opts.brushYaw = (opts.brushYaw + deg * Math.PI / 180 + Math.PI * 2) % (Math.PI * 2);
    renderPopover();
    refreshBrushPreview();
    return true;
  }

  function showSegment(e, a, b, snapped, occupied = false) {
    const label = $("#hint"), dx = b[0] - a[0], dz = b[1] - a[1];
    const length = Math.hypot(dx, dz);
    if (length < .3) { label.hidden = true; return; }
    const metres = length.toLocaleString("ru-RU", {maximumFractionDigits: 1});
    const prev = draft.points.at(-2);
    let angle = "";
    if (prev && tool === "road") {
      const incoming = Math.atan2(a[1] - prev[1], a[0] - prev[0]);
      const turn = Math.atan2(dz, dx) - incoming;
      angle = ` · ${Math.round(Math.acos(Math.min(1, Math.max(-1, Math.cos(turn)))) * 180 / Math.PI)}°`;
    }
    label.dataset.occupied = String(occupied);
    label.textContent = occupied ? "Участок занят" : `${snapped ? "◎  " : ""}${metres} м${angle}`;
    label.style.left = `clamp(4px, ${e.sx + 15}px, calc(100% - 108px))`;
    label.style.top = `clamp(4px, ${e.sy + 15}px, calc(100% - 28px))`;
    label.hidden = false;
  }

  function bindBar() {
    $("#toolbar").addEventListener("click", (e) => {
      const b = e.target.closest("[data-tool]");
      if (!b) return;
      if (!S()) return App.toast("Сначала откройте сцену", "warn");
      if (tool === b.dataset.tool && groupOf(tool)) {
        shelfOpen = !shelfOpen;
        renderBar();
      } else set(b.dataset.tool);
    });
    $("#popover").addEventListener("wheel", e => {
      const strip = e.target.closest(".shelf-strip, .brush-presets");
      if (!strip || strip.scrollWidth <= strip.clientWidth || e.ctrlKey || e.metaKey || Math.abs(e.deltaX) >= Math.abs(e.deltaY)) return;
      const step = e.deltaMode === 1 ? 16 : e.deltaMode === 2 ? strip.clientWidth : 1;
      const before = strip.scrollLeft;
      strip.scrollLeft += e.deltaY * step;
      if (strip.scrollLeft !== before) e.preventDefault();
    }, {passive: false});
    $("#popover").addEventListener("click", (e) => {
      const b = e.target.closest("button");
      if (!b || b.disabled) return;
      const d = b.dataset;
      if (d.shelfTool) {
        if (d.shelfTool !== tool) set(d.shelfTool);
        return;
      }
      if (d.fold !== undefined) { shelfOpen = false; return renderBar(); }
      if (d.openLibrary) return App.setLibraryCategory(d.openLibrary);
      if (d.draw) {
        if (d.draw === "done") return enter();
        if (d.draw === "cancel") return escape();
        if (!draft || opts.answerRoute && draft.points.length === 1) return;
        if (tool === "road") {
          const step = draft.points.length - 1;
          if (step > 0 && App.state.undo.at(-1) === draft.roadSteps[step - 1].snapshot &&
              JSON.stringify(S()) === draft.roadSteps[step].snapshot) App.undo();
          return;
        }
        draft.points.pop();
        if (!draft.points.length) return finishDraft(true);
        Scene3D.setDraft({kind:"line", points:draft.points, closed:tool === "lawn"});
        renderPopover();
        return;
      }
      if (d.pocketSide) opts.pocketSide = d.pocketSide;
      if (d.preset) opts.preset = d.preset;
      if (d.railType) opts.railType = d.railType;
      if (d.road) opts.roadKind = d.road;
      if (d.mark) { opts.mark = d.mark; finishDraft(true); }
      if (d.markDirection) opts.markDirection = d.markDirection;
      if (d.actor) opts.actorType = d.actor;
      if (d.prop) opts.prop = d.prop;
      if (d.sign) opts.sign = d.sign;
      if (d.answerMode) { finishDraft(true); opts.answerMode = d.answerMode; }
      if (d.answerLetter) opts.answerLetter = d.answerLetter;
      if (d.answerStyle) opts.answerArrowhead = d.answerStyle === "arrow";
      if (d.annotationStyle) opts.annotationStyle = d.annotationStyle;
      if (d.tpl) return applyTemplate(d.tpl);
      if (d.sceneFormat) return applySceneFormat(d.sceneFormat);
      if (d.brushMode) opts.brushMode = d.brushMode;
      if (d.brushScale) opts.brushScale = Number(d.brushScale);
      if (d.brushTurn) return rotateBrush(Number(d.brushTurn));
      if (d.brushSpacing) opts.brushSpacing = Number(d.brushSpacing);
      if (d.brushVariation) opts.brushVariation++;
      if (d.brushLibrary) return App.setLibraryCategory?.("decor");
      if (d.lightType) { opts.tram = d.lightType === "tram"; opts.reversible = d.lightType === "reversible"; Scene3D.requestRender?.(); }
      renderPopover();
      refreshBrushPreview();
    });
  }

  // ---- ready-made junctions -----------------------------------------------------------------
  // A dialog or network response can outlive the scene (or the geometry) it describes.
  function roadEditStillCurrent(scene, snapshot) {
    return S() === scene && App.state.id === scene.id && $("#home-screen").hidden &&
      !App.state.locked.has("roads") && JSON.stringify(scene) === snapshot;
  }

  function applySceneFormat(format) {
    if (!["standard", "compact"].includes(format)) return;
    return applyTemplate(format === "compact" ? "straight" : "cross", {format, crop:format === "compact" ? 45 : 90});
  }
  async function applyTemplate(kind, options = {}) {
    const s = S();
    if (!s) return;
    if (App.state.locked.has("roads")) return App.toast("Слой дорог заблокирован", "warn");
    const snapshot = JSON.stringify(s);
    const traced = s.roads.some((r) => !r.auto);
    const ok = await App.confirm(options.format ? "Сменить формат сцены?" : "Заменить дороги сцены?", options.format
      ? `${options.format === "compact" ? "Прямая дорога · 90 × 90 м" : "Перекрёсток · 180 × 180 м"}. Дороги, разметка и газоны построятся заново. Остальные объекты сохранят координаты. Можно отменить ⌘Z.`
      : traced
      ? "Дороги, разметка и газоны сцены построятся заново по выбранному перекрёстку. Дома, деревья, машины и ответы останутся. Можно отменить ⌘Z."
      : "Дороги сцены построятся заново. Можно отменить ⌘Z.", "Заменить");
    if (!ok || !roadEditStillCurrent(s, snapshot)) return;
    App.edit((sc) => {
      if (options.format) {
        if (sc.terrain && options.crop !== sc.crop) App.terrainEditor.resize(sc.terrain, sc.crop || 90, options.crop);
        sc.crop = options.crop;
        sc.sceneFormat = options.format;
      }
      sc.layout = Layout.template(kind, sc.crop || 90);
      sc.roads = []; sc.markings = []; sc.lawns = [];
      sc.routes = sc.routes.filter((r) => ["choice", "actor", "guide", "annotation"].includes(r.kind));
    });
    App.select([]);
    set("select");
    if (options.format) Scene3D.fit?.();
    App.toast("Готово: дороги, разметка и маршруты построены", "good");
  }

  // Authored outlines are already editable. Keep the compatibility entry point
  // for old controls, but never reconstruct a source road from detected exits.
  function editRoads() {
    const s = S();
    if (!s || App.state.locked.has("roads")) return;
    const road = s.roads.find(r => !App.isGeneratedSurface(r));
    const street = s.layout?.streets[0];
    set("select");
    if (road) App.select({t: "road", id: road.id});
    else if (street) App.select({t: "street", id: street.id});
    else App.select([]);
    App.showInspector?.();
    return s;
  }
  const convertScene = editRoads;

  // ---- the pointer ---------------------------------------------------------------------------
  function onPointer(e) {
    if (!S()) return;
    if (e.type === "cancel") {
      if (drag) { App.cancelDrag(); drag = null; $("#marquee").hidden = true; clearEditPreview(); }
      return;
    }
    if (e.type === "leave") { $("#hint").hidden = true; pointerInView = false; if (tool === "answer" && !draft) Scene3D.setDraft(null); Scene3D.setGhost(null); Scene3D.setBrushPreview?.(null); if (["brush","pocket"].includes(tool)) Scene3D.setDraft(null); setHover(null); return; }
    if (e.world) { lastWorld = e.world; pointerInView = true; }
    const handler = HANDLERS[tool] || HANDLERS.select;
    const before = draft?.points.length;
    if (e.type === "down" && ["road", "pocket", "track", "lawn"].includes(tool) && App.state.locked.has("roads")) return App.toast("Слой дорог заблокирован", "warn");
    handler[e.type]?.(e);
    if (draft && !draft.owner) draft.owner = S();
    if (before !== draft?.points.length) renderPopover();
  }

  function setHover(ref) {
    if (App.sameRef(ref, hoverRef) || (!ref && !hoverRef)) return;
    hoverRef = ref;
    Scene3D.setHover(ref && ref.t !== "turn" && ref.t !== "bend" ? ref : null);
    $("#view").style.cursor = ref ? (ref.t === "turn" ? "grab" : ref.point || ref.t === "node" || ref.t === "bend" ? "move" : "pointer") : "";
  }

  const skipLocked = (ref) => !App.pickable(ref);
  const authoredSurface = ref => ["road", "lawn", "marking"].includes(ref.t) && !App.isGeneratedSurface(App.objectOf(ref));

  // Select and move.
  const select = {
    down(e) {
      const h = e.labelRef && App.pickable(e.labelRef) ? e.labelRef : Scene3D.hitAt(e.sx, e.sy, skipLocked);
      const pointScope=App.markingEditRefs();
      if (!h || pointScope.length && !h.point && ["street","road","lawn"].includes(h.t)) {
        drag = { kind: "marquee", x0: e.sx, y0: e.sy, add: e.shift, pointScope, fallback:h }; return;
      }
      if (h.t === "turn") return startTurn(e);
      if (e.alt && ["stop", "letter"].includes(h.t)) return;
      if (h.t === "letter") {
        App.select({t:"route",id:h.id}); App.beginDrag();
        const at = AnswerMark.position(App.objectOf({t:"route",id:h.id}));
        drag = {kind:"letter",id:h.id, offset:e.world ? [at[0]-e.world.x,at[1]-e.world.z] : [0,0]}; return;
      }
      if (h.t === "stop" && Layout.controlsPlayer(S())) { App.select({ t: "stop" }); App.beginDrag(); drag = { kind: "stop" }; return; }
      if (h.point) {
        if(App.isMarkingVertex(h)) {
          if(e.shift){App.toggle(h);return;}
          if(!App.state.sel.some(r=>App.sameSelectionRef(r,h)))App.select(h);
          if(!e.world)return;
          const refs=App.state.sel.filter(r=>App.isMarkingVertex(r)&&App.pickable(r));
          App.beginDrag();
          drag={kind:"vertices",refs,start:e.world,screen:[e.sx,e.sy],moved:false,rawSurface:true,
            base:refs.map(r=>[...App.pointsOfRef(r)[r.v]])};return;
        }
        App.select({ ...h, v: h.v });
        App.beginDrag();
        drag = { kind: "point", ref: h, moved: false, rawSurface: authoredSurface(h) };
        return;
      }
      if (h.t === "bend") {
        const st = Layout.streetOf(S().layout, h.id);
        if (!st || !e.world) return;
        const a = Layout.nodeOf(S().layout, st.a), b = Layout.nodeOf(S().layout, st.b);
        const mid = st.bend ? [(a.x + 2 * st.bend[0] + b.x) / 4, (a.z + 2 * st.bend[1] + b.z) / 4] : [(a.x + b.x) / 2, (a.z + b.z) / 2];
        App.beginDrag();
        drag = { kind: "bend", id: h.id, start: e.world, screen: [e.sx, e.sy], moved: false,
          offset: [mid[0] - e.world.x, mid[1] - e.world.z] };
        return;
      }
      const already = App.state.sel.some((r) => App.sameRef(r, h));
      if (e.shift) { App.toggle(h); return; }
      // Road bodies and handles can be grabbed immediately. The screen-space threshold keeps
      // an ordinary click from moving them; lawns still select first.
      const thing = h === e.labelRef || (h.t === "marking" && App.objectOf(h)?.type === "zebra") || ["pocket", "decor", "sign", "actor", "officer", "light", "node", "street", "road", "stop"].includes(h.t);
      if (!already) App.select(h);
      if (!already && !thing) return;
      // Alt copies objects; for road geometry it temporarily disables snapping.
      if (e.alt && !["node", "street"].includes(h.t) && !App.duplicate(0)) return;
      App.beginDrag();
      const refs = App.state.sel.filter(ref => App.pickable(ref)).map(ref => ({...ref}));
      const nodeRef = h.t === "node" && refs.length === 1 ? h : null;
      const node = nodeRef && Layout.nodeOf(S().layout, nodeRef.id);
      const nodeIds = new Set();
      for (const ref of refs) {
        if (ref.t === "node") nodeIds.add(ref.id);
        if (ref.t === "street") {
          const st = Layout.streetOf(S().layout, ref.id);
          if (st) { nodeIds.add(st.a); nodeIds.add(st.b); }
        }
      }
      const linked = nodeRef && Layout.streetsAt(S().layout, nodeRef.id);
      const anchor = linked?.length === 1 && Layout.nodeOf(S().layout, linked[0].a === nodeRef.id ? linked[0].b : linked[0].a);
      drag = { kind: "move", start: e.world, last: e.world, screen: [e.sx, e.sy], moved: false,
        refs, nodeRef, nodeIds: [...nodeIds], applied: [0, 0], rawSurface: refs.length > 0 && refs.every(authoredSurface),
        offset: node ? [node.x - e.world.x, node.z - e.world.z] : [0, 0],
        anchor: anchor ? [anchor.x, anchor.z] : null };
    },
    move(e) {
      if (!drag) return setHover(Scene3D.hitAt(e.sx, e.sy, skipLocked));
      if (drag.kind === "marquee") {
        const m = $("#marquee");
        const x0 = Math.min(drag.x0, e.sx), y0 = Math.min(drag.y0, e.sy), x1 = Math.max(drag.x0, e.sx), y1 = Math.max(drag.y0, e.sy);
        if (x1 - x0 + y1 - y0 < 6) return;
        m.hidden = false;
        Object.assign(m.style, { left: x0 + "px", top: y0 + "px", width: x1 - x0 + "px", height: y1 - y0 + "px" });
        drag.rect = [x0, y0, x1, y1];
        return;
      }
      if (!e.world) return;
      if (drag.kind === "turn") return turnMove(e);
      if (drag.kind === "letter") {
        return App.dragMove((s) => { const rt = s.routes.find((x) => x.id === drag.id); if (rt) rt.labelPosition = [r3(e.world.x + drag.offset[0]), r3(e.world.z + drag.offset[1])]; });
      }
      if (drag.kind === "stop") {
        // Free mode accepts only a fully supported car footprint (including the roundabout island).
        // Street mode keeps its lane/stop-distance behaviour.
        return App.dragMove((s) => {
          if (Layout.isFreePlayer(s)) return Layout.movePlayer(s, [e.world.x, e.world.z]);
          const plan = Layout.playerPlan(s);
          if (!plan) return;
          const line = Layout.lineFrom(s.layout, plan.st, plan.nid);
          let best = 0, bd = Infinity;
          for (let d = 2; d < plan.total - 1; d += 0.25) {
            const p = Layout.along(line, d).p, dd = Math.hypot(p[0] - e.world.x, p[1] - e.world.z);
            if (dd < bd) { bd = dd; best = d; }
          }
          const sPt = Layout.along(line, best);
          const tin = [-sPt.t[0], -sPt.t[1]];
          const rDir = [-tin[1], tin[0]];
          const lateral = (e.world.x - sPt.p[0]) * rDir[0] + (e.world.z - sPt.p[1]) * rDir[1];
          const lanes = plan.lanes || Layout.laneOffsets(plan.st);
          let bestLane = 0, minLaneDist = Infinity;
          for (let i = 0; i < lanes.length; i++) {
            const d = Math.abs(lateral - lanes[i]);
            if (d < minLaneDist) { minLaneDist = d; bestLane = i; }
          }
          s.layout.player = {
            ...s.layout.player,
            street: plan.st.id,
            toward: plan.nid,
            questionAt: r3(Math.max(plan.stopLineDistance + 2.4, best)),
            lane: bestLane,
          };
        });
      }
      if (drag.kind === "vertices") {
        if(!drag.moved && !pastDragThreshold(e))return;
        drag.moved=true;
        const dx=snapGrid(e.world.x-drag.start.x,e),dz=snapGrid(e.world.z-drag.start.z,e);
        return App.dragMove(()=>drag.refs.forEach((r,i)=>{
          const pts=App.pointsOfRef(r);if(pts?.[r.v])pts[r.v]=[r3(drag.base[i][0]+dx),r3(drag.base[i][1]+dz)];
        }),{rebuild:false,surfaces:true});
      }
      if (drag.kind === "point") {
        drag.moved = true;
        const ref = drag.ref;
        return App.dragMove(() => {
          const o = App.objectOf(ref);
          if (ref.t === "route" && ["manoeuvre", "guide"].includes(o?.kind) && ref.v === 0) return;
          if (ref.t === "route" && S().id === "mini_regulator" && ((o?.kind === "manoeuvre" && ref.v === 0) || (o?.kind === "approach" && ref.v === o.points.length - 1))) return;
          if (ref.t === "route" && o?.kind === "approach" && Layout.controlsPlayer(S()) && (!o.manual || ref.v === 0 || ref.v === o.points.length - 1)) return;
          if (ref.t === "route" && o) {
            Layout.editPlayerRoute(S(), o);
          }
          const pts = App.pointsOfRef(ref);
          if (pts && pts[ref.v]) pts[ref.v] = [r3(snapGrid(e.world.x, e)), r3(snapGrid(e.world.z, e))];
          if (ref.t === "route" && o) {
            if (o.kind === "approach" && pts && ref.v === pts.length - 1) {
              S().stop.x = pts[ref.v][0];
              S().stop.z = pts[ref.v][1];
            } else if (o.kind === "actor" && ref.v === 0 && pts) {
              const a = S().actors.find((x) => x.route === o.id || x.id === o.id.replace("actor_", ""));
              if (a) a.pos = [pts[0][0], pts[0][1]];
            }
          }
        }, drag.rawSurface ? {rebuild: false, surfaces: true} : {});
      }
      if (drag.kind === "bend") {
        if (!drag.moved && !pastDragThreshold(e)) return;
        drag.moved = true;
        App.dragMove((s) => {
          const st = Layout.streetOf(s.layout, drag.id);
          if (!st) return;
          const a = Layout.nodeOf(s.layout, st.a), b = Layout.nodeOf(s.layout, st.b);
          const middle = [(a.x + b.x) / 2, (a.z + b.z) / 2];
          const m = [snapGrid(e.world.x + drag.offset[0], e), snapGrid(e.world.z + drag.offset[1], e)];
          const straight = !e.alt && nearOnScreen(m, middle, 7);
          st.bend = straight ? null : [r3(2 * m[0] - middle[0]), r3(2 * m[1] - middle[1])];
          Scene3D.setDraft(straight ? {kind: "line", points: [], snap: middle} : null);
          const line = Layout.centreline(s.layout, st);
          editHint(e, `${Layout.polyLen(line).toLocaleString("ru-RU", {maximumFractionDigits: 1})} м`);
        });
        return;
      }
      if (drag.kind === "move") {
        if (!drag.moved && !pastDragThreshold(e)) return;
        drag.moved = true;
        App.dragMove((s) => {
          if (drag.nodeRef) {
            let p = [snapGrid(e.world.x + drag.offset[0], e), snapGrid(e.world.z + drag.offset[1], e)];
            if (e.shift && drag.anchor) {
              const dx = p[0] - drag.anchor[0], dz = p[1] - drag.anchor[1], length = Math.hypot(dx, dz);
              const angle = Math.round(Math.atan2(dx, dz) / (Math.PI / 12)) * Math.PI / 12;
              p = [drag.anchor[0] + Math.sin(angle) * length, drag.anchor[1] + Math.cos(angle) * length];
            }
            drag.snap = Layout.moveNode(s, drag.nodeRef.id, p, {snap: !e.alt});
            const target = drag.snap?.node || drag.snap?.port || drag.snap?.street;
            Scene3D.setDraft(target ? {kind: "line", points: [], snap: drag.snap.p, snapKind: drag.snap.port ? "port" : "node"} : null);
            const n = Layout.nodeOf(s.layout, drag.nodeRef.id);
            if (drag.anchor && n) {
              const dx = n.x - drag.anchor[0], dz = n.z - drag.anchor[1];
              const angle = ((Math.atan2(dx, dz) * 180 / Math.PI) % 360 + 360) % 360;
              editHint(e, `${Math.hypot(dx, dz).toLocaleString("ru-RU", {maximumFractionDigits: 1})} м · ${Math.round(angle)}°`);
            }
            return;
          }
          let dx, dz;
          if (drag.nodeIds.length) {
            const total = [snapGrid(e.world.x - drag.start.x, e), snapGrid(e.world.z - drag.start.z, e)];
            [dx, dz] = Layout.moveNodes(s, drag.nodeIds, [total[0] - drag.applied[0], total[1] - drag.applied[1]]);
            drag.applied[0] += dx; drag.applied[1] += dz;
          } else { dx = e.world.x - drag.last.x; dz = e.world.z - drag.last.z; }
          drag.last = e.world;
          for (const ref of drag.refs) if (!["node", "street"].includes(ref.t)) App.moveRef(s, ref, dx, dz);
        }, drag.rawSurface ? {rebuild: false, surfaces: true} : {});
      }
    },
    up(e) {
      const d = drag;
      drag = null;
      if (!d) return;
      if (d.kind === "marquee") {
        $("#marquee").hidden = true;
        if (d.rect) {
          const found = Scene3D.inRect(...d.rect, skipLocked, d.pointScope);
          App.select(found.length || !d.pointScope?.length ? found : d.pointScope, { add: d.add });
        } else if (!d.add) App.select(d.fallback || []);
        return;
      }
      if (d.kind === "move" && d.nodeRef && d.moved) {
        // Join only the node shown by the live snap marker, never an unseen neighbour.
        if ((d.snap?.node || d.snap?.street) && !e.alt) {
          let joined;
          App.dragMove((sc) => { joined = Layout.connectNode(sc, d.nodeRef.id, d.snap); });
          if (joined) App.select({t: "node", id: joined});
        }
      }
      if (["turn", "point", "bend", "letter", "stop"].includes(d.kind) || d.moved) App.endDrag(d.rawSurface ? {rebuild: false} : {});
      else App.cancelDrag();
      clearEditPreview();
      App.renderPanels?.();
    },
    dblclick(e) {
      // A point more on a route, a road's or lawn's outline: double click on its line.
      const sel = App.state.sel;
      if (sel.length !== 1 || !e.world) return;
      let ref = sel[0];
      if (ref.t === "actor") {
        const a = App.objectOf(ref);
        const r = a && (App.S.routes || []).find((x) => x.id === (a.route || `actor_${a.id}`));
        if (r) ref = { t: "route", id: r.id };
      }
      const pts = App.pointsOfRef(ref);
      if (!pts) return;
      const o = App.objectOf(ref);
      if (ref.t === "marking" && ["arrow","stop_text","bus_stop"].includes(o?.type)) return;
      if (ref.t === "route" && o?.kind === "approach" && !o.manual) return;
      const closed = ref.t === "road" || ref.t === "lawn";
      let best = -1, bd = 3;
      for (let i = 0; i < pts.length - (closed ? 0 : 1); i++) {
        const a = pts[i], b = pts[(i + 1) % pts.length];
        const d = segDist([e.world.x, e.world.z], a, b);
        if (d < bd) { bd = d; best = i; }
      }
      if (best < 0) return;
      App.edit(() => {
        if (ref.t === "route" && o) {
          Layout.editPlayerRoute(S(), o);
        }
        pts.splice(best + 1, 0, [r3(e.world.x), r3(e.world.z)]);
      }, authoredSurface(ref) ? {rebuild: false} : {});
      App.select({ ...ref, v: best + 1 });
    },
  };

  function pastDragThreshold(e) {
    if (!Scene3D.screenOf) return Math.hypot(e.world.x - drag.start.x, e.world.z - drag.start.z) >= .3;
    return Math.hypot(e.sx - drag.screen[0], e.sy - drag.screen[1]) >= 3;
  }

  function nearOnScreen(a, b, pixels) {
    if (!Scene3D.screenOf) return Math.hypot(a[0] - b[0], a[1] - b[1]) < .5;
    const p = Scene3D.screenOf(...a), q = Scene3D.screenOf(...b);
    return Math.hypot(p.x - q.x, p.y - q.y) < pixels;
  }

  function editHint(e, text) {
    const label = $("#hint");
    label.dataset.occupied = "false";
    label.textContent = text;
    label.style.left = `clamp(4px, ${e.sx + 15}px, calc(100% - 150px))`;
    label.style.top = `clamp(4px, ${e.sy + 15}px, calc(100% - 28px))`;
    label.hidden = false;
  }

  function clearEditPreview() {
    Scene3D.setDraft(null);
    $("#hint").hidden = true;
  }

  function segDist(p, a, b) {
    const dx = b[0] - a[0], dz = b[1] - a[1], l2 = dx * dx + dz * dz || 1;
    const t = Math.max(0, Math.min(1, ((p[0] - a[0]) * dx + (p[1] - a[1]) * dz) / l2));
    return Math.hypot(p[0] - (a[0] + t * dx), p[1] - (a[1] + t * dz));
  }

  function startTurn(e) {
    const th = Scene3D.turnHandle;
    App.beginDrag();
    drag = { kind: "turn", cx: th.cx, cz: th.cz };
  }
  function turnMove(e) {
    const yaw = Math.atan2(e.world.x - drag.cx, e.world.z - drag.cz);
    const snapped = e.shift ? yaw : Math.round(yaw / (Math.PI / 12)) * (Math.PI / 12);
    App.dragMove(() => {
      for (const ref of App.state.sel) {
        const o = App.objectOf(ref);
        if (ref.t === "stop" && Layout.isFreePlayer(S())) Layout.rotatePlayer(S(), snapped);
        else if (o && o.pos) o.yaw = r3(snapped);
      }
    });
  }

  // A participant moved on a planned road stands on the nearest lane, facing the traffic.
  // Hand: the view moves (scene3d does it while the tool is on).
  const hand = {};

  // ---- road: click by click, each step a street ------------------------------------------------
  const road = {
    move(e) {
      if (!e.world) return;
      const s = S();
      const snapped = Layout.snapPoint(s.layout ? s : { ...s, layout: { nodes: [], streets: [] } }, [e.world.x, e.world.z]);
      const at = snapped.p, anchor = draft?.points.at(-1);
      const target = snapped.node || snapped.port || snapped.street;
      const occupied = anchor && s.layout && Layout.overlapsStreet(s.layout, anchor, at);
      Scene3D.setDraft({
        kind: occupied ? "line" : "road", colour: occupied ? 0xf77666 : undefined,
        points: anchor ? [anchor] : target ? [] : [at], cursor: anchor ? at : null,
        width: Layout.widthOf({kind:opts.roadKind}), snap: target ? at : null, snapKind: snapped.port ? "port" : "node",
      });
      if (!draft) setHover(null);
      else showSegment(e, anchor, at, target, occupied);
    },
    down(e) {
      if (!e.world) return;
      const s = S();
      const snapped = Layout.snapPoint(s.layout ? s : { ...s, layout: { nodes: [], streets: [] } }, [e.world.x, e.world.z]);
      if (!draft) {
        draft = {points: [snapped.p], roadSteps: [{point: snapped.p, snapshot: JSON.stringify(s)}]};
        road.move(e);
        return;
      }
      const a = draft.points.at(-1), b = snapped.p;
      if (Math.hypot(b[0] - a[0], b[1] - a[1]) < 3) return finishDraft();
      if (s.layout && Layout.overlapsStreet(s.layout, a, b)) return App.toast("Этот участок уже занят дорогой", "warn");
      App.edit((sc) => {
        Layout.ensureEditablePlan(sc);
        Layout.addStreet(sc, a, b, opts.roadKind);
      });
      draft.roadSteps.splice(draft.points.length, Infinity, {point: b, snapshot: JSON.stringify(s)});
      draft.points.push(b);
      renderPopover();
      road.move(e);
    },
    dblclick() { finishDraft(); },
  };

  // ---- markings: lines by clicks; automatic stop lines by a click at a junction's arm -----------
  const marking = {
    move(e) {
      if (draft && e.world) {
        draft.cursor = [snapGrid(e.world.x, e), snapGrid(e.world.z, e)];
        showSegment(e, draft.points.at(-1), draft.cursor);
        const bus = opts.mark === "bus_stop";
        const points = [...draft.points,draft.cursor].slice(0,2);
        const side = bus ? BusStopMark.chooseSide(S(),{...BusStopMark.defaults,points}) : 1;
        Scene3D.setDraft({kind:bus ? "bus_stop" : ["arrow", "stop_text"].includes(opts.mark) ? opts.mark : "line", direction:opts.markDirection, side, points:draft.points, cursor:draft.cursor, colour:bus ? 0xf5b025 : 0xffffff});
      }
    },
    down(e) {
      if (!e.world) return;
      if (App.state.locked.has("marks")) return App.toast("Слой разметки заблокирован", "warn");
      const s = S(), p = [snapGrid(e.world.x, e), snapGrid(e.world.z, e)];
      if (opts.mark === "stop" && Layout.controlsPlayer(s)) return toggleStopLine(p);
      if (!draft) draft = { points: [] };
      if (sameDraftPoint(p)) return;
      draft.points.push(p);
      if (["arrow", "stop_text", "zebra"].includes(opts.mark) && draft.points.length === 2 && Math.hypot(p[0] - draft.points[0][0], p[1] - draft.points[0][1]) < 1) {
        draft.points.pop();
        return App.toast(opts.mark === "zebra" ? "Расстояние между краями перехода должно быть не меньше метра" : "Задайте стрелку длиной не меньше метра", "warn");
      }
      if (opts.mark === "bus_stop" && draft.points.length === 2 && (BusStopMark.length(draft) < 2 || BusStopMark.length(draft) > 60)) {
        draft.points.pop(); return App.toast("Задайте длину остановки от 2 до 60 м", "warn");
      }
      if (["stop", "zebra", "arrow", "stop_text", "bus_stop"].includes(opts.mark) && draft.points.length === 2) return finishDraft();
      marking.move(e);
    },
    dblclick() { finishDraft(); },
  };

  // The end of a street nearest to the point (at a junction or a dead end): its stop line on or off.
  function toggleStopLine(p) {
    const s = S(), L = s.layout;
    let best = null;
    for (const st of L.streets) {
      for (const nid of [st.a, st.b]) {
        const n = Layout.nodeOf(L, nid), kind = Layout.nodeKind(L, n, s.crop || 90);
        if (kind === "border" || kind === "joint") continue;
        const line = Layout.lineFrom(L, st, nid);
        const at = Layout.along(line, Math.min(12, Layout.polyLen(line) / 2)).p;
        const d = Math.hypot(at[0] - p[0], at[1] - p[1]);
        if (d < 14 && (!best || d < best.d)) best = { d, st, end: st.a === nid ? "a" : "b" };
      }
    }
    if (!best) return App.toast("Кликните на дорогу у перекрёстка", "warn");
    App.edit((sc) => {
      const st = Layout.streetOf(sc.layout, best.st.id);
      st.ends = st.ends || {};
      st.ends[best.end] = { ...(st.ends[best.end] || {}) };
      st.ends[best.end].stop = !st.ends[best.end].stop;
    });
  }

  // ---- lawn: a polygon -------------------------------------------------------------------------
  const lawn = {
    move(e) {
      if (!draft || !e.world) return;
      const cursor = [snapGrid(e.world.x, e), snapGrid(e.world.z, e)];
      showSegment(e, draft.points.at(-1), cursor);
      Scene3D.setDraft({ kind: "line", points: draft.points, cursor, closed: true, colour: 0x2bc280 });
    },
    down(e) {
      if (!e.world) return;
      const p = [snapGrid(e.world.x, e), snapGrid(e.world.z, e)];
      if (!draft) draft = { points: [] };
      if (draft.points.length >= 3 && Math.hypot(p[0] - draft.points[0][0], p[1] - draft.points[0][1]) < 2) return finishDraft();
      if (sameDraftPoint(p)) return;
      draft.points.push(p);
      lawn.move(e);
    },
    dblclick() { finishDraft(); },
  };

  // ---- answers, unlabelled lines and single-click letter tokens -------------------------------
  const answer = {
    move(e) {
      if (!e.world) return;
      if (opts.answerMode === "letter" && !opts.pathFor && !opts.answerRoute) {
        const label = AnswerMark.free(S()).includes(opts.answerLetter) ? opts.answerLetter : AnswerMark.free(S())[0];
        return Scene3D.setDraft(label ? {kind: "letter", label, cursor: [r3(e.world.x), r3(e.world.z)]} : null);
      }
      if (draft) Scene3D.setDraft({kind: opts.answerMode === "annotation" && !opts.pathFor && !opts.answerRoute ? "annotation" : "line", style: opts.annotationStyle, points: draft.points, cursor: [r3(e.world.x), r3(e.world.z)], colour: opts.answerMode === "annotation" ? '#20242b' : Catalog.LETTER_COLOUR[opts.answerLetter] || 0xe0533d});
    },
    down(e) {
      if (!e.world) return;
      if (App.state.locked.has("routes")) return App.toast("Слой ответов и маршрутов заблокирован", "warn");
      if (opts.answerMode === "text" && !opts.pathFor && !opts.answerRoute) {
        return; // Open on release: pointerdown is followed by native canvas focus.
      }
      if (opts.answerMode === "letter" && !opts.pathFor && !opts.answerRoute) {
        const ref = App.edit(s => AnswerMark.create(s, opts.answerLetter, [], [r3(e.world.x), r3(e.world.z)], true));
        if (!ref) return App.toast("Все буквы уже в сцене", "warn");
        App.select(ref);
        renderPopover(); answer.move(e);
        return;
      }
      if (!opts.pathFor && !opts.answerRoute && opts.answerMode === "answer" && !AnswerMark.free(S()).length) return App.toast("Все буквы уже в сцене", "warn");
      if (!draft) draft = { points: [] };
      const point = [r3(e.world.x), r3(e.world.z)];
      if (!draft.points.length || Math.hypot(point[0]-draft.points.at(-1)[0],point[1]-draft.points.at(-1)[1]) > .01) draft.points.push(point);
      answer.move(e);
    },
    up(e) {
      if (opts.answerMode === "text" && !opts.pathFor && !opts.answerRoute && e.world && !App.state.locked.has("routes"))
        editText(null, [e.world.x,e.world.z]);
    },
    dblclick() { finishDraft(); },
  };

  // ---- placing things: participants, lights, props --------------------------------------------------
  function ghostFor(kind, w, yaw) {
    const s = S();
    let x = w.x, z = w.z, y = yaw ?? 0, url = null, half = [1, 1], scale = 1;
    if (kind === "preset") {
      const preset = typeof ParkingPresets !== "undefined" && ParkingPresets.get(App.state.catalog,opts.preset);
      half = preset ? [preset.half[1],preset.half[0]] : [10,10];
      // The full site footprint previews the space required by all its parts.
    } else if (kind === "actor") {
      const tpl = App.state.catalog.actorTypes[opts.actorType];
      url = tpl ? `/asset/scene/${tpl.asset}` : null;
      half = [tpl?.halfLength || 2, tpl?.halfWidth || 0.9];
      if (App.planScene() && Catalog.ACTORS[opts.actorType]?.lane && yaw === null) {
        const hit = Layout.nearestLane(App.planScene(), [x, z]);
        if (hit && hit.d < 5) y = hit.yaw;
      }
    } else if (kind === "sign") {
      url = null;
      half = [0.3, 1.5];
      y = yaw ?? Math.PI;
      const spot = s.layout && yaw === null && !Layout.onMedian(s, [x, z]) ? lightSpot([x, z]) : null;
      if (spot) {
        // A little further out than a traffic light: before the junction, on the right.
        x = r3(spot.pos[0] + Math.sin(spot.yaw) * 2); z = r3(spot.pos[1] + Math.cos(spot.yaw) * 2); y = spot.yaw;
      }
    } else if (kind === "officer") {
      half = [0.4, 0.4];
      x = snapGrid(x); z = snapGrid(z);
      y = yaw ?? 0;
    } else if (kind === "light") {
      const isTram = !!opts.tram;
      const asset = (isTram ? (App.state.catalog?.lightTramAsset || App.state.catalog?.lightAssets?.tram) : null) || App.state.catalog?.lightAsset;
      url = asset ? `/asset/scene/${asset}` : null;
      half = isTram ? [0.7, 0.5] : [0.5, 0.5];
      if (opts.reversible) { url = "/asset/models/street/traffic_head_reversible.glb"; half = [1,.5]; }
      const spot = s.layout && yaw === null && !Layout.onMedian(s, [x, z]) ? lightSpot([x, z]) : null;
      if (spot) { x = spot.pos[0]; z = spot.pos[1]; y = spot.yaw; }
      else if (yaw === null) y = Math.PI;
    } else {
      url = opts.prop === "parked" ? "/asset/models/vehicles/sedan.glb" : `/asset/scenery/${opts.prop}.glb`;
      const size = App.catalogSize(opts.prop) || [2, 2, 2];
      half = [size[2] / 2, size[0] / 2];
      x = snapGrid(x); z = snapGrid(z);
    }
    return { url, x, z, yaw: y, half, scale, kind, ...(kind === "light" && opts.reversible ? {signalMount:{reversible:"off",mount:"cantilever"}} : {}) };
  }

  // Where a traffic light stands for the arm of a junction nearest to p: on the right corner before the
  // junction, facing the cars that come (as in the scenes made from the tickets).
  function lightSpot(p) {
    const s = S(), L = s.layout;
    let best = null;
    for (const n of L.nodes) {
      const kind = Layout.nodeKind(L, n, s.crop || 90);
      if (kind !== "junction" && kind !== "ring") continue;
      for (const st of Layout.streetsAt(L, n.id)) {
        const line = Layout.lineFrom(L, st, n.id);
        const others = Layout.streetsAt(L, n.id).filter((x) => x !== st).map(Layout.widthOf);
        const back = n.ring ? n.ring.r + 2 : Math.max(...others) / 2 + 4.3;
        const a = Layout.along(line, back);
        const tin = [-a.t[0], -a.t[1]];
        const rightIn = [-tin[1], tin[0]];
        const off = Layout.widthOf(st) / 2 + 1.2;
        const pos = [a.p[0] + rightIn[0] * off, a.p[1] + rightIn[1] * off];
        const d = Math.hypot(pos[0] - p[0], pos[1] - p[1]);
        if (d < 18 && (!best || d < best.d)) best = { d, pos: pos.map(r3), yaw: r3(Layout.heading([-tin[0], -tin[1]])) };
      }
    }
    return best;
  }

  function placer(kind) {
    return {
      move(e) {
        if (!e.world) return;
        if (drag && drag.kind === "place") {
          const dx = e.world.x - drag.g.x, dz = e.world.z - drag.g.z;
          if (Math.hypot(dx, dz) > 0.8) { drag.yaw = Math.atan2(dx, dz); drag.turned = true; }
          Scene3D.setGhost({ ...drag.g, yaw: drag.turned ? drag.yaw : drag.g.yaw });
          return;
        }
        Scene3D.setGhost(ghostFor(kind, e.world, placeYaw));
      },
      down(e) {
        if (!e.world) return;
        drag = { kind: "place", g: ghostFor(kind, e.world, placeYaw), turned: false };
      },
      up() {
        if (!drag || drag.kind !== "place") return;
        const g = drag.g, yaw = drag.turned ? drag.yaw : g.yaw;
        if (drag.turned) placeYaw = yaw;
        drag = null;
        place(kind, g, yaw);
      },
    };
  }

  function place(kind, g, yaw) {
    const s = S(), cat = App.state.catalog;
    let ref = null;
    if (kind === "preset") {
      const preset = typeof ParkingPresets !== "undefined" && ParkingPresets.get(cat,opts.preset);
      if (!preset) return;
      if (["decor","roads","marks"].some(layer => App.state.locked.has(layer))) return App.toast("Разблокируйте дороги, разметку и окружение для установки локации", "warn");
      ref = App.edit(sc => ParkingPresets.place(sc,preset,[r3(g.x),r3(g.z)],yaw));
      set("select");
    } else if (kind === "actor") {
      const tpl = cat.actorTypes[opts.actorType];
      if (!tpl) return App.toast("Для этого типа нет модели", "bad");
      ref = App.edit((sc) => {
        const id = App.uniqueId(`${opts.actorType}_`, sc.actors.map((a) => a.id));
        const onRails = opts.actorType === "tram" && Tracks.nearest(sc, [g.x, g.z]);
        const lane = !!App.planScene() && Catalog.ACTORS[opts.actorType].lane && Scene3D.onRoad(g.x, g.z) && !(onRails && onRails.d < 6);
        sc.actors.push({ id, type: opts.actorType, name: Catalog.ACTORS[opts.actorType].name, asset: tpl.asset, route: null,
          pos: [r3(g.x), r3(g.z)], yaw: r3(yaw), scale: [1, 1, 1], maxSpeed: tpl.maxSpeed ?? 10, clearDistance: tpl.clearDistance ?? 6,
          halfLength: tpl.halfLength ?? 2, halfWidth: tpl.halfWidth ?? 0.9, behaviour: { staysPut: !lane, waitsForPlayer: true },
          ...(lane ? { way: "straight" } : {}) });
        if (onRails && onRails.d < 6) {
          const a = sc.actors.at(-1);
          ActorSignals.setMoving(a, true);
          a.track = onRails.track.id;
          // The way along the rails nearest to the heading it was put down with.
          const pts = onRails.track.points;
          const fw = [pts.at(-1)[0] - pts[0][0], pts.at(-1)[1] - pts[0][1]];
          a.trackDir = fw[0] * Math.sin(yaw) + fw[1] * Math.cos(yaw) >= 0 ? 1 : -1;
          delete a.way;
        }
        // A pedestrian put down near a zebra crosses the road by it.
        const walk = opts.actorType === "pedestrian" && Layout.zebraPath(sc, [r3(g.x), r3(g.z)]);
        if (walk && Math.hypot(walk[1][0] - g.x, walk[1][1] - g.z) < 12) {
          const a = sc.actors.at(-1);
          sc.routes.push({ id: `actor_${id}`, kind: "actor", points: walk });
          a.route = `actor_${id}`;
          a.behaviour.staysPut = false;
          a.yaw = r3(Math.atan2(walk[1][0] - walk[0][0], walk[1][1] - walk[0][1]));
        }
        return { t: "actor", id };
      });
    } else if (kind === "sign") {
      ref = App.edit((sc) => {
        sc.signs = sc.signs || [];
        const id = App.uniqueId("sign_", sc.signs.map((o) => o.id));
        sc.signs.push({ id, code: opts.sign, pos: [r3(g.x), r3(g.z)], yaw: r3(yaw), ...(opts.sign === "8.13" ? { mainRoad: ["south", "west"] } : {}), ...(opts.sign==='5.33'?{zoneVariant:'plain'}:{}) });
        return { t: "sign", id };
      });
    } else if (kind === "officer") {
      ref = App.edit((sc) => {
        sc.officers = sc.officers || [];
        const id = App.uniqueId("officer_", sc.officers.map((o) => o.id));
        sc.officers.push({ id, pos: [r3(g.x), r3(g.z)], yaw: r3(yaw), gesture: "sides" });
        return { t: "officer", id };
      });
    } else if (kind === "light") {
      const isTram = !!opts.tram;
      const asset = (isTram ? (cat.lightTramAsset || cat.lightAssets?.tram) : null) || cat.lightAsset;
      if (!asset) return App.toast("Нет модели светофора", "bad");
      ref = App.edit((sc) => {
        const id = App.uniqueId("light_", sc.lights.map((l) => l.id));
        const state0 = sc.lights.find(l=>!l.reversible)?.state || "green";
        sc.lights.push({ id, pos: [r3(g.x), r3(g.z)], yaw: r3(yaw), scale: 1, arrow: null, tram: isTram ? "straight" : null, state: state0, asset,
          ...(opts.reversible ? {reversible:"off",mount:"cantilever",reach:4.5,armSide:"left",clearance:5.5} : {}) });
        return { t: "light", id };
      });
    } else {
      ref = App.edit((sc) => {
        const id = App.uniqueId("decor_", sc.decor.map((d) => d.id));
        sc.decor.push({ prop: opts.prop, pos: [r3(g.x), r3(g.z)], yaw: r3(yaw), scale: [1, 1, 1], tint: null, id });
        return { t: "decor", id };
      });
    }
    if (ref) App.select(ref);
  }

  // A pocket is placed by its mouth, then sized independently in the inspector.
  function pocketAt(e) {
    const p = RoadPocket.placement(S(),[e.world.x,e.world.z],placeYaw,e.alt);
    // When snapped, the polygon winding chooses the outside of the road.
    if (p.side !== opts.pocketSide) p.yaw += Math.PI;
    p.side = opts.pocketSide;
    return p;
  }
  function pocketPreview(p) {
    Scene3D.setDraft({kind:"pocket", points:RoadPocket.outline(p), closed:true, bare:true});
  }
  const pocket = {
    move(e) {
      if (!e.world) return;
      if (drag?.kind === "pocket") {
        const dx=e.world.x-drag.p.pos[0],dz=e.world.z-drag.p.pos[1];
        if (Math.hypot(dx,dz)>.8) {drag.p.yaw=Math.atan2(dx,dz);drag.turned=true;}
        pocketPreview(drag.p);
      } else pocketPreview(pocketAt(e));
    },
    down(e) {
      if (!e.world || !App.pickable({t:"pocket"})) return;
      drag={kind:"pocket",p:pocketAt(e),turned:false};
      pocketPreview(drag.p);
    },
    up() {
      if (drag?.kind !== "pocket") return;
      const value=drag.p;
      drag=null;
      if (!App.pickable({t:"pocket"})) return;
      const ref=App.edit(sc=>{
        sc.pockets ||= [];
        const id=App.uniqueId("pocket_",sc.pockets.map(p=>p.id));
        sc.pockets.push({...value,id});
        return {t:"pocket",id};
      });
      set("select"); App.select(ref);
    },
  };

  // ---- environment brush: preview and placement share one collision-checked plan ------------
  let lastBrushPreview = 0;
  const brush = {
    move(e) {
      if (!e.world) return;
      // Drawing is sampled by distance, the outline is capped at 30 fps on dense scenes.
      if (drag?.kind === "brush") brushAt(e);
      if (Date.now() - lastBrushPreview < 32) return;
      brushPreview(e);
      lastBrushPreview = Date.now();
    },
    down(e) {
      if (!e.world) return;
      if (!App.pickable({ t: "decor" })) return App.toast("Откройте и разблокируйте слой «Окружение»", "warn");
      App.beginDrag();
      drag = { kind: "brush", erase: e.alt, last: null, placed: 0, removed: 0 };
      brushAt(e);
      brushPreview(e);
    },
    up(e) {
      if (drag?.kind !== "brush") return;
      if (e?.world) brushAt(e);
      const result = drag;
      drag = null;
      App.endDrag({ rebuild: false });
      App.renderPanels?.();
      if (!result.placed && !result.removed && !result.erase) App.toast("Здесь нет свободного места: сдвиньте кисть от дороги или объектов", "warn");
      if (e?.world) brushPreview(e);
    },
  };
  function circle(c, r) {
    return Array.from({ length: 36 }, (_, i) => [c[0] + Math.cos((i / 36) * Math.PI * 2) * r, c[1] + Math.sin((i / 36) * Math.PI * 2) * r]);
  }
  function brushPreview(e) {
    if (!App.pickable({ t: "decor" })) { Scene3D.setDraft(null); Scene3D.setBrushPreview?.(null); return; }
    const point = [e.world.x, e.world.z], erase = e.alt || drag?.erase;
    const radius = EnvironmentBrush.diameter(opts, App.state.catalog) / 2;
    Scene3D.setDraft({ kind: "line", points: circle(point, radius), cursor: null, colour: erase ? 0xed4621 : 0x0574f8, closed: true, bare: true });
    if (erase) {
      const objects = (S().decor || []).filter(d => EnvironmentBrush.matches(opts, d) && Math.hypot(d.pos[0] - point[0], d.pos[1] - point[1]) <= radius);
      Scene3D.setBrushPreview?.({ accepted: [], rejected: objects.map(d => ({ ...d, polygon: EnvironmentBrush.footprint(d, App.state.catalog) })) });
      return;
    }
    Scene3D.setBrushPreview?.(EnvironmentBrush.plan(S(), App.state.build, App.state.catalog, opts, point));
  }
  function brushAt(e) {
    const point = [e.world.x, e.world.z];
    const step = Math.max(1, EnvironmentBrush.interval(opts, App.state.catalog));
    const previous = drag.last;
    if (previous && Math.hypot(point[0] - previous[0], point[1] - previous[1]) < (drag.erase ? Math.min(3, step / 3) : step)) return;
    // Interpolate large mouse moves, rather than leaving holes on a fast stroke.
    const length = previous ? Math.hypot(point[0] - previous[0], point[1] - previous[1]) : 0;
    const count = previous ? Math.min(12, Math.max(1, Math.floor(length / (drag.erase ? Math.min(3, step / 3) : step)))) : 1;
    let mutated = false;
    for (let i = 1; i <= count; i++) {
      const p = previous ? [previous[0] + (point[0] - previous[0]) * i / count, previous[1] + (point[1] - previous[1]) * i / count] : point;
      if (drag.erase || e.alt) {
        const removed = EnvironmentBrush.erase(S(), App.state.catalog, opts, p);
        drag.removed += removed; mutated ||= removed > 0;
      } else {
        const planned = EnvironmentBrush.plan(S(), App.state.build, App.state.catalog, opts, p);
        const ids = EnvironmentBrush.append(S(), planned);
        drag.placed += ids.length; mutated ||= ids.length > 0;
      }
    }
    drag.last = point;
    if (mutated) App.dragMove(() => {}, { rebuild: false });
  }

  // Tram tracks: a line by clicks, its points snap onto the tracks already there.
  const track = {
    move(e) {
      if (!e.world) return;
      const p = Tracks.snap(S(), [r3(e.world.x), r3(e.world.z)]);
      if (draft) showSegment(e, draft.points.at(-1), p);
      Scene3D.setDraft({ kind: "line", points: draft ? draft.points : [], cursor: p, colour: 0x8b5cf6 });
    },
    down(e) {
      if (!e.world) return;
      if (!draft) draft = { points: [] };
      const p = Tracks.snap(S(), [r3(e.world.x), r3(e.world.z)]);
      if (sameDraftPoint(p)) return;
      draft.points.push(p);
      track.move(e);
    },
    dblclick() { finishDraft(); },
  };

  const HANDLERS = { select, hand, road, pocket, preset:placer("preset"), junction: select, marking, lawn, track, answer, actor: placer("actor"), light: placer("light"), officer: placer("officer"), sign: placer("sign"), prop: placer("prop"), brush };

  // ---- finishing a drawing ------------------------------------------------------------------------
  function sameDraftPoint(p) {
    const last = draft?.points.at(-1);
    return last && Math.hypot(p[0] - last[0], p[1] - last[1]) < .05;
  }

  function finishDraft(cancel = false) {
    const d = draft;
    if (d && !cancel && tool !== "road" && d.points.length < (tool === "lawn" ? 3 : 2)) return;
    draft = null;
    Scene3D.setDraft(null);
    if (d) renderPopover();
    if (!d || cancel) return;
    if (["track", "lawn"].includes(tool) && App.state.locked.has("roads")) return App.toast("Слой дорог заблокирован", "warn");
    if (tool === "answer" && App.state.locked.has("routes")) return App.toast("Слой ответов и маршрутов заблокирован", "warn");
    const pts = d.points;
    if (tool === "marking" && pts.length >= 2) {
      if (App.state.locked.has("marks")) return App.toast("Слой разметки заблокирован", "warn");
      const ref = App.edit((s) => {
        const id = App.uniqueId("mark_", s.markings.map((m) => m.id));
        const m = { id, ...Layout.lineFields(opts.mark), colour: "white", points: pts };
        if (opts.mark === "stop") m.width = 0.4;
        if (opts.mark === "zebra") m.length = 4;
        if (opts.mark === "bus_stop") { Object.assign(m,BusStopMark.defaults); m.colour="yellow"; m.side=BusStopMark.chooseSide(s,m); }
        if (opts.mark === "stop_text") m.width = 2.6;
        if (opts.mark === "arrow") { m.direction = opts.markDirection; m.width = 2.6; }
        s.markings.push(m);
        return { t: "marking", id };
      });
      App.select(ref);
      if (opts.mark === "bus_stop") set("select");
    } else if (tool === "track" && pts.length >= 2) {
      const ref = App.edit((s) => {
        s.tracks = s.tracks || [];
        const id = App.uniqueId("track_", s.tracks.map((t) => t.id));
        s.tracks.push({ id, points: pts, render: true, railType: opts.railType });
        return { t: "track", id };
      });
      App.select(ref);
    } else if (tool === "lawn" && pts.length >= 3) {
      const ref = App.edit((s) => {
        const id = App.uniqueId("lawn_", s.lawns.map((l) => l.id));
        s.lawns.push({ id, outer: pts, holes: [] });
        return { t: "lawn", id };
      });
      App.select(ref);
    } else if (tool === "answer" && pts.length >= 2 && opts.pathFor) {
      const aid = opts.pathFor;
      opts.pathFor = null;
      App.edit((s) => {
        const a = s.actors.find((x) => x.id === aid);
        if (!a) return;
        const rid = `actor_${a.id}`;
        s.routes = s.routes.filter((r) => r.id !== rid);
        s.routes.push({ id: rid, kind: "actor", manual: true, points: [[a.pos[0], a.pos[1]], ...pts] });
        a.route = rid;
        ActorSignals.setMoving(a,true);
      });
      App.select({ t: "actor", id: aid });
      set("select");
    } else if (tool === "answer" && opts.answerRoute && pts.length >= 2) {
      const id = opts.answerRoute;
      App.edit(s => { const r = s.routes.find(r => r.id === id); if (r) { r.points = pts; delete r.display; r.arrowhead = opts.answerArrowhead; } });
      set("select"); App.select({t:"route", id});
    } else if (tool === "answer" && opts.answerMode === "annotation" && pts.length >= 2) {
      const points=AnnotationLine.clean(pts);
      if(points.length<2 || AnnotationLine.length(points)<.1)return App.toast("Линия слишком короткая", "warn");
      const ref=App.edit(s=>{
        const id=App.uniqueId('annotation_',s.routes.map(r=>r.id));
        s.routes.push({id,kind:'annotation',style:opts.annotationStyle,smooth:true,colour:'#20242b',width:.16,points});
        return {t:'route',id};
      });
      App.select(ref);
    } else if (tool === "answer" && pts.length >= 2) {
      const mid = pts[Math.floor(pts.length / 2)];
      const ref = App.edit(s => AnswerMark.create(s, opts.answerLetter, pts, mid, false, opts.answerArrowhead));
      if (ref) App.select(ref);
      else App.toast("Все буквы заняты", "warn");
      renderPopover();
    }
  }

  function escape() {
    if (drag) { App.cancelDrag(); drag = null; $("#marquee").hidden = true; clearEditPreview(); return; }
    if (draft) {
      const id = opts.answerRoute;
      finishDraft(true);
      if (id) { set("select"); App.select({t:"route",id}); }
      return;
    }
    if (tool !== "select") return set("select");
    App.select([]);
  }
  function enter() {
    if (draft) finishDraft();
  }

  // Shows the selection, or the whole scene.
  function fitSelection() {
    const sel = App.state.sel;
    const pts = [];
    for (const ref of sel) {
      const o = App.objectOf(ref);
      if (!o) continue;
      if (ref.t === "pocket") pts.push(...RoadPocket.outline(o));
      else if (o.pos) pts.push(o.pos);
      else if (ref.t === "node") pts.push([o.x, o.z]);
      else if (ref.t === "street") Layout.centreline(S().layout, o).forEach((p) => pts.push(p));
      else if (o.kind === "choice" && o.display === "letter" && o.labelPosition) pts.push(o.labelPosition);
      else (App.pointsOfRef(ref) || []).forEach((p) => pts.push(p));
    }
    if (!pts.length) return Scene3D.fit();
    const xs = pts.map((p) => p[0]), zs = pts.map((p) => p[1]);
    const pad = 12;
    Scene3D.fit([Math.min(...xs) - pad, Math.min(...zs) - pad, Math.max(...xs) + pad, Math.max(...zs) + pad]);
  }

  // A prop chosen in the library: placing it is the next click.
  function pickProp(prop) {
    opts.prop = prop;
    // The library can be used as the source of a repeating brush without leaving that tool.
    if (tool === "brush") {
      opts.brushMode = "selected";
      renderPopover();
      refreshBrushPreview();
    } else set("prop", { keepLibrary: true });
  }
  function pickPreset(id) { opts.preset=id; set("preset",{keepLibrary:true}); }
  function pickSign(code) {
    opts.sign = code;
    set("sign", { keepLibrary: true });
  }
  function pickActor(type) {
    opts.actorType = type;
    set("actor", { keepLibrary: true });
  }
  // The next drawing with the answer tool is a participant's path.
  function drawPathFor(id) {
    set("answer");
    opts.pathFor = id;
    renderPopover();
  }

  function drawAnswerRoute(id, arrowhead = true) {
    const r = S().routes.find(r => r.id === id);
    if (!r || App.isLocked({t:"route", id})) return;
    set("answer"); opts.answerRoute = id; opts.answerArrowhead = arrowhead;
    draft = {owner: S(), points: [[...AnswerMark.position(r)]]};
    renderPopover();
  }

  function pickLight(tram = false) {
    opts.reversible = tram === "reversible";
    opts.tram = !opts.reversible && !!tram;
    set("light", { keepLibrary: true });
  }

  // Dropped from the library onto the view.
  function dropAt(sx, sy, item) {
    const w = Scene3D.worldAt(sx, sy);
    if (!w || !S()) return;
    if (item.kind === "preset") { opts.preset=item.id; place("preset",ghostFor("preset",w,null),0); }
    else if (item.kind === "prop") { opts.prop = item.id; place("prop", ghostFor("prop", w, null), 0); }
    else if (item.kind === "actor") { opts.actorType = item.id; const g = ghostFor("actor", w, null); place("actor", g, g.yaw); }
    else if (item.kind === "light") { opts.reversible = item.id === "light_reversible"; opts.tram = !opts.reversible && !!(item.tram || item.id === "light_tram"); const g = ghostFor("light", w, null); place("light", g, g.yaw); }
    else if (item.kind === "officer") place("officer", ghostFor("officer", w, null), 0);
    else if (item.kind === "sign") { opts.sign = item.id; const g = ghostFor("sign", w, null); place("sign", g, g.yaw); }
  }

  function init() {
    renderBar();
    bindBar();
    Scene3D.on("pointer", onPointer);
    Scene3D.on("camera", () => { $("#hint").hidden = true; });
    const view = $("#view");
    view.addEventListener("dragover", (e) => { if (e.dataTransfer.types.includes("text/x-scene-item")) { e.preventDefault(); e.dataTransfer.dropEffect = "copy"; } });
    view.addEventListener("drop", (e) => {
      const raw = e.dataTransfer.getData("text/x-scene-item");
      if (!raw) return;
      e.preventDefault();
      const r = view.getBoundingClientRect();
      dropAt(e.clientX - r.left, e.clientY - r.top, JSON.parse(raw));
    });
  }

  function editText(route, at) {
    if (App.state.locked.has("routes") || document.querySelector('.scene-text-input')) return;
    at = at || [(route.points[0][0]+route.points.at(-1)[0])/2,(route.points[0][1]+route.points.at(-1)[1])/2];
    const input=document.createElement('input'), point=Scene3D.screenOf(...at);
    input.className='scene-text-input';input.type='text';input.maxLength=120;
    input.placeholder='Введите текст';input.value=route?.text || '';
    input.setAttribute('aria-label','Текст на сцене');
    input.style.left=point.x+'px';input.style.top=point.y+'px';
    document.querySelector('#view').appendChild(input);
    let done=false;
    const finish=cancel=>{
      if(done)return;done=true;const value=input.value.trim();input.remove();
      if(cancel || !value)return;
      let ref;
      App.edit(sc=>{
        if(route){route.text=value;ref={t:'route',id:route.id};}
        else {const id=App.uniqueId('text_',sc.routes.map(r=>r.id));sc.routes.push({id,kind:'annotation',style:'text',text:value,textSize:1,textAngle:0,points:[[at[0]-.1,at[1]],[at[0]+.1,at[1]]]});ref={t:'route',id};}
      });
      set('select');App.select(ref);
    };
    input.addEventListener('keydown',e=>{e.stopPropagation();if(e.key==='Enter'){e.preventDefault();finish(false);}if(e.key==='Escape'){e.preventDefault();finish(true);}});
    input.addEventListener('pointerdown',e=>e.stopPropagation());
    input.addEventListener('blur',()=>finish(false));input.focus();input.select();
  }
  return { editText, init, set, current, list: () => LIST, escape, enter, fitSelection, pickProp, pickPreset, pickActor, pickSign, pickLight, drawPathFor, drawAnswerRoute, editRoads, convertScene,
    get touchDraggable() { return tool !== "answer" && !!HANDLERS[tool]?.up; },
    applyTemplate, applySceneFormat, renderBar, lightSpot, rotateBrush, get opts() { return opts; } };
})();
