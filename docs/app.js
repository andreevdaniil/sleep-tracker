const STORAGE_KEY = "sleep-tracker-pwa-v1";
const PERSISTED_KEYS = ["sessions", "checklistItems"];
const ICONS = {
  log: "☾",
  history: "◷",
  analytics: "▵"
};

const METRICS = [
  {
    key: "duration",
    title: "Средняя длительность сна",
    shortTitle: "Длительность",
    tint: "primary",
    average: (sessions) => average(sessions.map((session) => sessionDurationHours(session))),
    pointValue: (session) => sessionDurationHours(session),
    label: (value) => formatHoursShort(value),
    domain: (points) => [0, Math.max(8, Math.ceil(maxPointValue(points)) + 1)]
  },
  {
    key: "awakenings",
    title: "Среднее число пробуждений",
    shortTitle: "Пробуждения",
    tint: "accent",
    average: (sessions) => average(sessions.map((session) => Number(session.awakenings))),
    pointValue: (session) => Number(session.awakenings),
    label: (value) => formatCompact(value),
    domain: (points) => [0, Math.max(3, Math.ceil(maxPointValue(points)) + 1)]
  },
  {
    key: "bedtime",
    title: "Среднее время засыпания",
    shortTitle: "Время засыпания",
    tint: "highlight",
    average: (sessions) => circularAverageHour(sessions.map((session) => new Date(session.bedtime))),
    pointValue: (session) => hourValue(new Date(session.bedtime)),
    label: (value) => formatHourValue(value),
    domain: () => [0, 24]
  },
  {
    key: "wakeTime",
    title: "Среднее время пробуждения",
    shortTitle: "Время пробуждения",
    tint: "positive",
    average: (sessions) => circularAverageHour(sessions.map((session) => new Date(session.wakeTime))),
    pointValue: (session) => hourValue(new Date(session.wakeTime)),
    label: (value) => formatHourValue(value),
    domain: () => [0, 24]
  },
  {
    key: "morningState",
    title: "Среднее состояние утром",
    shortTitle: "Состояние утром",
    tint: "accent",
    average: (sessions) => average(sessions.map((session) => Number(session.morningState))),
    pointValue: (session) => Number(session.morningState),
    label: (value) => `${formatCompact(value)}/10`,
    domain: () => [0, 10]
  },
  {
    key: "fallAsleepEase",
    title: "Средняя легкость засыпания",
    shortTitle: "Легкость засыпания",
    tint: "highlight",
    average: (sessions) => average(sessions.map((session) => Number(session.fallAsleepEase))),
    pointValue: (session) => Number(session.fallAsleepEase),
    label: (value) => `${formatCompact(value)}/10`,
    domain: () => [0, 10]
  }
];

const state = {
  currentTab: "log",
  sessions: [],
  checklistItems: [],
  logDraft: createDefaultDraft(),
  editorDraft: null,
  editorSessionId: null,
  modal: null,
  toast: "",
  analyticsFilter: {
    preset: "month",
    customStart: toDateInputValue(addDays(new Date(), -13)),
    customEnd: toDateInputValue(new Date())
  },
  manageDrafts: {
    habit: "",
    positive: "",
    negative: ""
  }
};

let toastTimer = null;
const appElement = document.querySelector("#app");

hydrateState();
renderApp();
registerGlobalListeners();
registerServiceWorker();

function hydrateState() {
  const raw = localStorage.getItem(STORAGE_KEY);
  if (!raw) {
    return;
  }

  try {
    const parsed = JSON.parse(raw);
    PERSISTED_KEYS.forEach((key) => {
      if (Array.isArray(parsed[key])) {
        state[key] = parsed[key];
      }
    });
  } catch (error) {
    console.warn("Failed to load stored state", error);
  }
}

function persistState() {
  const payload = {};
  PERSISTED_KEYS.forEach((key) => {
    payload[key] = state[key];
  });
  localStorage.setItem(STORAGE_KEY, JSON.stringify(payload));
}

function renderApp() {
  appElement.innerHTML = `
    <div class="app-shell">
      ${renderTopbar()}
      <main class="screen-stack">${renderCurrentTab()}</main>
    </div>
    ${renderTabbar()}
    ${renderModal()}
    ${renderToast()}
  `;

  drawAllCharts();
}

function renderTopbar() {
  const titleByTab = {
    log: "Сон",
    history: "История",
    analytics: "Аналитика"
  };

  const trailing =
    state.currentTab === "log"
      ? `<button class="ghost-button" data-action="open-manage">Пункты</button>`
      : "";

  return `
    <header class="topbar">
      <div class="topbar-title">${titleByTab[state.currentTab]}</div>
      ${trailing}
    </header>
  `;
}

function renderCurrentTab() {
  switch (state.currentTab) {
    case "history":
      return renderHistoryScreen();
    case "analytics":
      return renderAnalyticsScreen();
    case "log":
    default:
      return renderLogScreen();
  }
}

function renderLogScreen() {
  return `
    ${renderHero(state.logDraft)}
    ${renderSessionForm({
      scope: "log",
      draft: state.logDraft,
      saveLabel: "Сохранить сон",
      saveAction: "save-log-draft",
      footnote: ""
    })}
  `;
}

function renderHero(draft) {
  const bedtime = parseDateTimeValue(draft.bedtime);
  const wakeTime = parseDateTimeValue(draft.wakeTime);
  const durationMs = calculateDurationMs(draft.bedtime, draft.wakeTime);

  return `
    <section class="hero">
      <div class="hero-label">Последняя ночь</div>
      <div class="hero-grid">
        <div class="hero-value">${formatDuration(durationMs)}</div>
        <div class="hero-side">
          <div class="hero-time">${formatTime(bedtime)} - ${formatTime(wakeTime)}</div>
          <div class="hero-date">${wakeTime ? formatSessionDate(wakeTime) : "Выбери время сна"}</div>
        </div>
      </div>
      <div class="pills-grid" style="margin-top: 16px;">
        ${renderMetricPill("Утро", `${draft.morningState}/10`, "accent")}
        ${renderMetricPill("Засыпание", `${draft.fallAsleepEase}/10`, "highlight")}
      </div>
    </section>
  `;
}

function renderSessionForm({ scope, draft, saveLabel, saveAction, footnote }) {
  return `
    <section class="card section-stack">
      <div class="section-head">
        <h2 class="section-title">Время</h2>
      </div>
      ${renderTimeField(scope, "bedtime", "Заснул", draft.bedtime)}
      ${renderTimeField(scope, "wakeTime", "Проснулся", draft.wakeTime)}
      ${isDraftValid(draft) ? "" : `<div class="validation-error">Проверь время сна</div>`}
    </section>

    <section class="card section-stack">
      ${renderScoreSelector(scope, "morningState", "Состояние утром", draft.morningState, "accent")}
      <div class="section-divider"></div>
      ${renderScoreSelector(scope, "fallAsleepEase", "Насколько легко было заснуть", draft.fallAsleepEase, "highlight")}
    </section>

    <section class="card section-stack">
      <h2 class="section-title">Пробуждения</h2>
      ${renderStepper(scope, draft.awakenings)}
    </section>

    <section class="card section-stack">
      <div class="section-head">
        <h2 class="section-title">Повторяющиеся пункты</h2>
        <button class="ghost-button" data-action="open-manage">Настроить</button>
      </div>
      ${
        state.checklistItems.length === 0
          ? `<p class="empty-copy">Пункты будут повторяться в каждой записи.</p>`
          : `
            ${renderChecklistBlock(scope, draft, "habit", "Привычки", "primary")}
            ${renderChecklistBlock(scope, draft, "positive", "Положительно влияло", "positive")}
            ${renderChecklistBlock(scope, draft, "negative", "Негативно влияло", "negative")}
          `
      }
    </section>

    <section class="card section-stack notes-stack">
      <h2 class="section-title">Заметки</h2>
      <textarea
        class="notes-field"
        placeholder="Что заметил по этой ночи"
        data-scope="${scope}"
        data-field="notes"
      >${escapeHtml(draft.notes)}</textarea>
    </section>

    <section class="card section-stack">
      <button
        class="primary-button ${isDraftValid(draft) ? "" : "is-disabled"}"
        data-action="${saveAction}"
      >
        ${saveLabel}
      </button>
      <div class="footnote">${footnote || ""}</div>
    </section>
  `;
}

function renderTimeField(scope, field, label, value) {
  return `
    <label class="time-row">
      <span class="time-row-label">${label}</span>
      <input
        type="datetime-local"
        value="${escapeAttribute(value)}"
        data-scope="${scope}"
        data-field="${field}"
      >
    </label>
  `;
}

function renderScoreSelector(scope, field, title, value, tint) {
  return `
    <div class="score-row">
      <div class="score-head">
        <div class="score-title">${title}</div>
        <div class="score-value tint-${tint}">${value}/10</div>
      </div>
      <div class="score-scroll">
        ${Array.from({ length: 11 }, (_, score) => {
          return `
            <button
              class="score-button tint-${tint} ${value === score ? "is-selected" : ""}"
              data-action="set-score"
              data-scope="${scope}"
              data-field="${field}"
              data-value="${score}"
            >
              ${score}
            </button>
          `;
        }).join("")}
      </div>
    </div>
  `;
}

function renderStepper(scope, value) {
  return `
    <div class="stepper">
      <div class="stepper-copy">
        <div class="stepper-title">Количество за ночь</div>
        <div class="stepper-value">${value}</div>
      </div>
      <div class="stepper-controls">
        <button
          class="stepper-button"
          data-action="adjust-awakenings"
          data-scope="${scope}"
          data-delta="-1"
        >
          −
        </button>
        <button
          class="stepper-button"
          data-action="adjust-awakenings"
          data-scope="${scope}"
          data-delta="1"
        >
          +
        </button>
      </div>
    </div>
  `;
}

function renderChecklistBlock(scope, draft, category, title, tint) {
  const items = checklistItemsByCategory(category);
  if (items.length === 0) {
    return "";
  }

  const selectedSet = new Set(selectionIdsForCategory(draft, category));
  return `
    <section class="section-stack">
      <div class="section-label">${title}</div>
      <div class="toggle-list">
        ${items
          .map((item) => {
            const selected = selectedSet.has(item.id);
            return `
              <button
                class="toggle-row tint-${tint} ${selected ? "is-selected" : ""}"
                data-action="toggle-item"
                data-scope="${scope}"
                data-category="${category}"
                data-item-id="${item.id}"
              >
                <span class="toggle-icon">${selected ? "✓" : ""}</span>
                <span class="toggle-label">${escapeHtml(item.title)}</span>
              </button>
            `;
          })
          .join("")}
      </div>
    </section>
  `;
}

function renderHistoryScreen() {
  const sessions = sortedSessionsDescending();

  if (sessions.length === 0) {
    return renderEmptyState(
      "История пока пустая",
      "Первая запись появится здесь сразу после сохранения сна."
    );
  }

  return `
    <section class="history-list">
      ${sessions
        .map((session) => {
          const wakeTime = new Date(session.wakeTime);
          const bedtime = new Date(session.bedtime);
          return `
            <button
              class="history-card"
              data-action="open-session"
              data-session-id="${session.id}"
            >
              <div class="card-header">
                <div class="card-title-wrap">
                  <h2 class="history-title">${formatSessionDate(wakeTime)}</h2>
                  <div class="time-summary">${formatTime(bedtime)} - ${formatTime(wakeTime)}</div>
                </div>
                <div class="history-duration">${formatDuration(sessionDurationMs(session))}</div>
                <div class="history-open">›</div>
              </div>
              <div class="pills-grid">
                ${renderMetricPill("Утро", `${session.morningState}/10`, "accent")}
                ${renderMetricPill("Засыпание", `${session.fallAsleepEase}/10`, "highlight")}
                ${renderMetricPill("Пробуждения", `${session.awakenings}`, "primary", true)}
              </div>
            </button>
          `;
        })
        .join("")}
    </section>
  `;
}

function renderMetricPill(label, value, tint, isFull = false) {
  return `
    <div class="metric-pill ${isFull ? "is-full" : ""}">
      <div class="pill-label">${label}</div>
      <div class="pill-value tint-${tint}">${value}</div>
    </div>
  `;
}

function renderAnalyticsScreen() {
  const sessions = filteredSessions();

  return `
    <section class="card section-stack">
      <div class="analytics-head">
        <h2 class="section-title">Период</h2>
        <div class="meta-label">${analyticsSummaryLabel()}</div>
      </div>
      <div class="filter-scroll">
        ${renderFilterChip("week", "7 дней")}
        ${renderFilterChip("month", "30 дней")}
        ${renderFilterChip("all", "Все")}
        ${renderFilterChip("custom", "Свой")}
      </div>
      ${
        state.analyticsFilter.preset === "custom"
          ? `
            <div class="date-range">
              ${renderDateRangeField("customStart", "С", state.analyticsFilter.customStart)}
              ${renderDateRangeField("customEnd", "По", state.analyticsFilter.customEnd)}
            </div>
          `
          : ""
      }
    </section>
    ${
      state.sessions.length === 0
        ? renderEmptyState(
            "Сначала добавь несколько ночей",
            "Когда появятся записи, здесь сразу будут средние значения и графики по каждой метрике."
          )
        : sessions.length === 0
          ? renderEmptyState(
              "В этом периоде пока пусто",
              "Смени фильтр или выбери другой диапазон, чтобы увидеть аналитику."
            )
          : `
            <section class="analytics-list">
              ${METRICS.map((metric) => renderMetricCard(metric, sessions)).join("")}
            </section>
          `
    }
  `;
}

function renderFilterChip(preset, label) {
  return `
    <button
      class="filter-chip ${state.analyticsFilter.preset === preset ? "is-selected" : ""}"
      data-action="set-filter-preset"
      data-preset="${preset}"
    >
      ${label}
    </button>
  `;
}

function renderDateRangeField(field, label, value) {
  return `
    <label class="field-label">
      <span>${label}</span>
      <input type="date" value="${escapeAttribute(value)}" data-action="set-filter-date" data-field="${field}">
    </label>
  `;
}

function renderMetricCard(metric, sessions) {
  const averageValue = metric.average(sessions);
  const points = metricPoints(metric, sessions);

  return `
    <button
      class="metric-card"
      data-action="open-metric"
      data-metric-key="${metric.key}"
    >
      <div class="metric-head">
        <div class="metric-copy">
          <div class="metric-title">${metric.shortTitle}</div>
          <div class="analytics-value tint-${metric.tint}">
            ${averageValue == null ? "Нет данных" : metric.label(averageValue)}
          </div>
        </div>
        <div class="metric-chevron">›</div>
      </div>
      <canvas class="chart mini-chart" data-chart-size="mini" data-metric-key="${metric.key}" data-point-source="${escapeAttribute(JSON.stringify(points))}"></canvas>
    </button>
  `;
}

function renderEmptyState(title, copy) {
  return `
    <section class="empty-state">
      <div class="empty-title">${title}</div>
      <p class="empty-copy">${copy}</p>
    </section>
  `;
}

function renderTabbar() {
  return `
    <nav class="tabbar" aria-label="Навигация">
      ${renderTabButton("log", "Запись")}
      ${renderTabButton("history", "История")}
      ${renderTabButton("analytics", "Аналитика")}
    </nav>
  `;
}

function renderTabButton(tab, label) {
  return `
    <button
      class="tab-button ${state.currentTab === tab ? "is-active" : ""}"
      data-action="switch-tab"
      data-tab="${tab}"
    >
      <span class="tab-icon">${ICONS[tab]}</span>
      <span class="tab-label">${label}</span>
    </button>
  `;
}

function renderModal() {
  if (!state.modal) {
    return "";
  }

  let content = "";
  if (state.modal.type === "detail") {
    content = renderSessionDetailModal(state.modal.sessionId);
  } else if (state.modal.type === "editor") {
    content = renderEditorModal();
  } else if (state.modal.type === "manage") {
    content = renderManageFactorsModal();
  } else if (state.modal.type === "metric") {
    content = renderMetricDetailModal(state.modal.metricKey);
  }

  return `
    <div class="sheet-backdrop" data-action="dismiss-modal-backdrop">
      <div class="sheet" role="dialog" aria-modal="true" data-sheet-root="true">
        ${content}
      </div>
    </div>
  `;
}

function renderSessionDetailModal(sessionId) {
  const session = sessionById(sessionId);
  if (!session) {
    return `
      <div class="sheet-head">
        <h2 class="sheet-title">Запись не найдена</h2>
        <button class="icon-button" data-action="close-modal">✕</button>
      </div>
      <p class="sheet-copy">Похоже, она уже была удалена.</p>
    `;
  }

  const bedtime = new Date(session.bedtime);
  const wakeTime = new Date(session.wakeTime);

  return `
    <div class="sheet-head">
      <h2 class="sheet-title">Сеанс сна</h2>
      <button class="icon-button" data-action="close-modal">✕</button>
    </div>
    <div class="sheet-content">
      <section class="detail-summary">
        <div class="card-kicker">${formatSessionDate(wakeTime)}</div>
        <div class="detail-duration">${formatDuration(sessionDurationMs(session))}</div>
        <div class="detail-time">${formatTime(bedtime)} - ${formatTime(wakeTime)}</div>
      </section>
      <section class="card detail-stack">
        <div class="detail-toolbar">
          <h3 class="section-title">Метрики</h3>
          <div style="display:flex; gap:10px;">
            <button class="ghost-button" data-action="open-editor" data-session-id="${session.id}">Изменить</button>
            <button class="danger-button" data-action="delete-session" data-session-id="${session.id}">Удалить</button>
          </div>
        </div>
        <div class="detail-metrics">
          ${renderMetricPill("Состояние утром", `${session.morningState}/10`, "accent")}
          ${renderMetricPill("Легкость засыпания", `${session.fallAsleepEase}/10`, "highlight")}
          ${renderMetricPill("Пробуждения", `${session.awakenings}`, "primary", true)}
        </div>
      </section>
      ${renderSnapshotSection("Привычки", session.habits, "primary")}
      ${renderSnapshotSection("Положительно влияло", session.positiveFactors, "positive")}
      ${renderSnapshotSection("Негативно влияло", session.negativeFactors, "negative")}
      ${
        session.notes.trim()
          ? `
            <section class="card">
              <h3 class="detail-section-title">Заметки</h3>
              <p class="detail-notes">${escapeHtml(session.notes)}</p>
            </section>
          `
          : ""
      }
    </div>
  `;
}

function renderSnapshotSection(title, items, tint) {
  if (!items.length) {
    return "";
  }

  return `
    <section class="card">
      <h3 class="detail-section-title">${title}</h3>
      <div class="detail-list">
        ${items
          .map(
            (item) => `
              <div class="detail-item">
                <span class="detail-check bg-${tint}">✓</span>
                <span class="factor-item-title">${escapeHtml(item.title)}</span>
              </div>
            `
          )
          .join("")}
      </div>
    </section>
  `;
}

function renderEditorModal() {
  const session = sessionById(state.editorSessionId);
  if (!session || !state.editorDraft) {
    return `
      <div class="sheet-head">
        <h2 class="sheet-title">Запись не найдена</h2>
        <button class="icon-button" data-action="close-modal">✕</button>
      </div>
      <p class="sheet-copy">Эта запись уже была удалена.</p>
    `;
  }

  return `
    <div class="sheet-head">
      <h2 class="sheet-title">Редактирование</h2>
      <button class="icon-button" data-action="close-modal">✕</button>
    </div>
    <div class="sheet-content">
      ${renderSessionForm({
        scope: "editor",
        draft: state.editorDraft,
        saveLabel: "Сохранить изменения",
        saveAction: "save-editor-draft",
        footnote: ""
      })}
    </div>
  `;
}

function renderManageFactorsModal() {
  return `
    <div class="sheet-head">
      <h2 class="sheet-title">Свои пункты</h2>
      <button class="icon-button" data-action="close-modal">✕</button>
    </div>
    <div class="sheet-content">
      ${renderManageCategory("habit", "Привычки", "Например: убрал телефон за 30 минут до сна.", "primary")}
      ${renderManageCategory("positive", "Положительно влияло", "Например: прогулка вечером.", "positive")}
      ${renderManageCategory("negative", "Негативно влияло", "Например: вечером смотрел новости.", "negative")}
    </div>
  `;
}

function renderManageCategory(category, title, subtitle, tint) {
  const items = checklistItemsByCategory(category);

  return `
    <section class="factor-card">
      <div class="factor-head">
        <h3 class="section-title">${title}</h3>
      </div>
      <div class="factor-subtitle">${subtitle}</div>
      ${
        items.length === 0
          ? `<p class="empty-copy">Пока пусто</p>`
          : `
            <div class="factor-stack">
              ${items
                .map(
                  (item) => `
                    <div class="factor-item">
                      <span class="factor-dot bg-${tint}"></span>
                      <span class="factor-item-title">${escapeHtml(item.title)}</span>
                      <button
                        class="factor-delete"
                        data-action="remove-checklist-item"
                        data-item-id="${item.id}"
                      >
                        ✕
                      </button>
                    </div>
                  `
                )
                .join("")}
            </div>
          `
      }
      <div class="factor-add">
        <input
          type="text"
          placeholder="Новый пункт"
          value="${escapeAttribute(state.manageDrafts[category] || "")}"
          data-action="set-manage-draft"
          data-category="${category}"
        >
        <button
          class="secondary-button"
          data-action="add-checklist-item"
          data-category="${category}"
        >
          Добавить
        </button>
      </div>
    </section>
  `;
}

function renderMetricDetailModal(metricKey) {
  const metric = metricByKey(metricKey);
  if (!metric) {
    return "";
  }

  const sessions = filteredSessions();
  const points = metricPoints(metric, sessions);
  const averageValue = metric.average(sessions);

  return `
    <div class="sheet-head">
      <h2 class="sheet-title">${metric.title}</h2>
      <button class="icon-button" data-action="close-modal">✕</button>
    </div>
    <div class="sheet-content">
      <section class="card section-stack">
        <div class="analytics-head">
          <h3 class="section-title">Период</h3>
          <div class="meta-label">${analyticsSummaryLabel()}</div>
        </div>
        <div class="analytics-value tint-${metric.tint}">
          ${averageValue == null ? "Нет данных" : metric.label(averageValue)}
        </div>
      </section>
      <section class="card section-stack">
        <canvas
          class="chart detail-chart"
          data-chart-size="detail"
          data-metric-key="${metric.key}"
          data-point-source="${escapeAttribute(JSON.stringify(points))}"
        ></canvas>
      </section>
    </div>
  `;
}

function renderToast() {
  return `
    <div class="toast ${state.toast ? "" : "is-hidden"}" aria-live="polite">
      ${escapeHtml(state.toast)}
    </div>
  `;
}

function registerGlobalListeners() {
  document.addEventListener("click", handleClick);
  document.addEventListener("input", handleInput);
  document.addEventListener("change", handleInput);
  document.addEventListener("keydown", handleKeydown);
}

function handleClick(event) {
  const trigger = event.target.closest("[data-action]");
  if (!trigger) {
    return;
  }

  const action = trigger.dataset.action;
  if (action === "dismiss-modal-backdrop" && event.target.closest("[data-sheet-root]")) {
    return;
  }

  switch (action) {
    case "switch-tab":
      state.currentTab = trigger.dataset.tab;
      renderApp();
      break;
    case "open-manage":
      openManageModal();
      break;
    case "close-modal":
      closeModal();
      break;
    case "dismiss-modal-backdrop":
      closeModal();
      break;
    case "set-score":
      setDraftField(trigger.dataset.scope, trigger.dataset.field, Number(trigger.dataset.value));
      renderApp();
      break;
    case "adjust-awakenings":
      adjustAwakenings(trigger.dataset.scope, Number(trigger.dataset.delta));
      renderApp();
      break;
    case "toggle-item":
      toggleSelection(
        trigger.dataset.scope,
        trigger.dataset.category,
        trigger.dataset.itemId
      );
      renderApp();
      break;
    case "save-log-draft":
      saveLogDraft();
      break;
    case "open-session":
      state.modal = { type: "detail", sessionId: trigger.dataset.sessionId };
      renderApp();
      break;
    case "open-editor":
      openEditor(trigger.dataset.sessionId);
      break;
    case "save-editor-draft":
      saveEditorDraft();
      break;
    case "delete-session":
      deleteSession(trigger.dataset.sessionId);
      break;
    case "set-filter-preset":
      state.analyticsFilter.preset = trigger.dataset.preset;
      renderApp();
      break;
    case "open-metric":
      state.modal = { type: "metric", metricKey: trigger.dataset.metricKey };
      renderApp();
      break;
    case "add-checklist-item":
      addChecklistItem(trigger.dataset.category);
      break;
    case "remove-checklist-item":
      removeChecklistItem(trigger.dataset.itemId);
      break;
    default:
      break;
  }
}

function handleInput(event) {
  const target = event.target;

  if (target.matches("[data-scope][data-field]")) {
    setDraftField(target.dataset.scope, target.dataset.field, target.value);
    if (target.dataset.field !== "notes") {
      renderApp();
    }
    return;
  }

  if (target.matches("[data-action='set-filter-date'][data-field]")) {
    state.analyticsFilter[target.dataset.field] = target.value;
    renderApp();
    return;
  }

  if (target.matches("[data-action='set-manage-draft'][data-category]")) {
    state.manageDrafts[target.dataset.category] = target.value;
  }
}

function handleKeydown(event) {
  if (event.key === "Escape" && state.modal) {
    closeModal();
  }
}

function setDraftField(scope, field, value) {
  const draft = scope === "editor" ? state.editorDraft : state.logDraft;
  if (!draft) {
    return;
  }

  draft[field] = value;
}

function adjustAwakenings(scope, delta) {
  const draft = scope === "editor" ? state.editorDraft : state.logDraft;
  if (!draft) {
    return;
  }

  draft.awakenings = clamp(Number(draft.awakenings) + delta, 0, 12);
}

function toggleSelection(scope, category, itemId) {
  const draft = scope === "editor" ? state.editorDraft : state.logDraft;
  if (!draft) {
    return;
  }

  const key = selectionKeyByCategory(category);
  const selected = new Set(draft[key]);
  if (selected.has(itemId)) {
    selected.delete(itemId);
  } else {
    selected.add(itemId);
  }
  draft[key] = Array.from(selected);
}

function saveLogDraft() {
  if (!isDraftValid(state.logDraft)) {
    showToast("Проверь время сна.");
    return;
  }

  upsertSession(state.logDraft);
  state.logDraft = createDefaultDraft();
  renderApp();
  showToast("Запись добавлена в историю.");
}

function openEditor(sessionId) {
  const session = sessionById(sessionId);
  if (!session) {
    showToast("Эта запись уже удалена.");
    return;
  }

  state.editorSessionId = session.id;
  state.editorDraft = createDraftFromSession(session);
  state.modal = {
    type: "editor",
    previous: { type: "detail", sessionId: session.id }
  };
  renderApp();
}

function saveEditorDraft() {
  if (!state.editorDraft || !state.editorSessionId) {
    return;
  }

  if (!isDraftValid(state.editorDraft)) {
    showToast("Проверь время сна.");
    return;
  }

  upsertSession(state.editorDraft, state.editorSessionId);
  const sessionId = state.editorSessionId;
  state.modal = { type: "detail", sessionId };
  state.editorDraft = null;
  state.editorSessionId = null;
  renderApp();
  showToast("Изменения сохранены.");
}

function deleteSession(sessionId) {
  const session = sessionById(sessionId);
  if (!session) {
    showToast("Запись уже удалена.");
    closeModal();
    return;
  }

  const confirmed = window.confirm("Удалить запись? Эту запись нельзя будет восстановить.");
  if (!confirmed) {
    return;
  }

  state.sessions = state.sessions.filter((item) => item.id !== sessionId);
  persistState();
  state.modal = null;
  state.editorDraft = null;
  state.editorSessionId = null;
  renderApp();
  showToast("Запись удалена.");
}

function addChecklistItem(category) {
  const title = (state.manageDrafts[category] || "").trim();
  if (!title) {
    showToast("Сначала введи название пункта.");
    return;
  }

  const duplicate = state.checklistItems.some(
    (item) =>
      item.category === category &&
      normalizeText(item.title) === normalizeText(title)
  );

  if (duplicate) {
    showToast("Такой пункт уже есть.");
    return;
  }

  state.checklistItems.push({
    id: uid(),
    title,
    category,
    createdAt: new Date().toISOString()
  });
  state.manageDrafts[category] = "";
  persistState();
  renderApp();
  showToast("Пункт добавлен.");
}

function removeChecklistItem(itemId) {
  const item = state.checklistItems.find((entry) => entry.id === itemId);
  if (!item) {
    return;
  }

  const confirmed = window.confirm(`Удалить пункт «${item.title}»?`);
  if (!confirmed) {
    return;
  }

  state.checklistItems = state.checklistItems.filter((entry) => entry.id !== itemId);
  persistState();
  renderApp();
  showToast("Пункт удален.");
}

function openManageModal() {
  state.modal = {
    type: "manage",
    previous: state.modal && state.modal.type !== "manage" ? state.modal : null
  };
  renderApp();
}

function closeModal() {
  if (state.modal && state.modal.previous) {
    state.modal = state.modal.previous;
  } else {
    state.modal = null;
  }
  renderApp();
}

function upsertSession(draft, editingId = null) {
  const bedtime = parseDateTimeValue(draft.bedtime);
  const wakeTime = parseDateTimeValue(draft.wakeTime);
  const existingSession = editingId ? sessionById(editingId) : null;

  if (!bedtime || !wakeTime) {
    return;
  }

  const session = {
    id: editingId || uid(),
    bedtime: bedtime.toISOString(),
    wakeTime: wakeTime.toISOString(),
    morningState: Number(draft.morningState),
    fallAsleepEase: Number(draft.fallAsleepEase),
    awakenings: Number(draft.awakenings),
    habits: snapshotsFromIds(draft.selectedHabitIds),
    positiveFactors: snapshotsFromIds(draft.selectedPositiveIds),
    negativeFactors: snapshotsFromIds(draft.selectedNegativeIds),
    notes: draft.notes.trim(),
    createdAt: existingSession ? existingSession.createdAt : new Date().toISOString()
  };

  const existingIndex = state.sessions.findIndex((entry) => entry.id === session.id);
  if (existingIndex >= 0) {
    state.sessions.splice(existingIndex, 1, session);
  } else {
    state.sessions.push(session);
  }

  persistState();
}

function snapshotsFromIds(ids) {
  return ids
    .map((id) => state.checklistItems.find((item) => item.id === id))
    .filter(Boolean)
    .sort((a, b) => a.title.localeCompare(b.title, "ru"))
    .map((item) => ({ id: item.id, title: item.title }));
}

function createDefaultDraft(referenceDate = new Date()) {
  const wake = new Date(referenceDate);
  wake.setHours(7, 30, 0, 0);

  const bedtime = new Date(wake);
  bedtime.setDate(bedtime.getDate() - 1);
  bedtime.setHours(23, 30, 0, 0);

  return {
    bedtime: toDateTimeInputValue(bedtime),
    wakeTime: toDateTimeInputValue(wake),
    morningState: 7,
    fallAsleepEase: 7,
    awakenings: 0,
    selectedHabitIds: [],
    selectedPositiveIds: [],
    selectedNegativeIds: [],
    notes: ""
  };
}

function createDraftFromSession(session) {
  return {
    bedtime: toDateTimeInputValue(new Date(session.bedtime)),
    wakeTime: toDateTimeInputValue(new Date(session.wakeTime)),
    morningState: Number(session.morningState),
    fallAsleepEase: Number(session.fallAsleepEase),
    awakenings: Number(session.awakenings),
    selectedHabitIds: session.habits.map((item) => item.id),
    selectedPositiveIds: session.positiveFactors.map((item) => item.id),
    selectedNegativeIds: session.negativeFactors.map((item) => item.id),
    notes: session.notes || ""
  };
}

function isDraftValid(draft) {
  const durationMs = calculateDurationMs(draft.bedtime, draft.wakeTime);
  return durationMs > 0 && durationMs <= 24 * 60 * 60 * 1000;
}

function calculateDurationMs(startValue, endValue) {
  const startDate = parseDateTimeValue(startValue);
  const endDate = parseDateTimeValue(endValue);
  if (!startDate || !endDate) {
    return 0;
  }

  const start = startDate.getTime();
  const end = endDate.getTime();
  return Math.max(0, end - start);
}

function sessionDurationMs(session) {
  return Math.max(0, new Date(session.wakeTime).getTime() - new Date(session.bedtime).getTime());
}

function sessionDurationHours(session) {
  return sessionDurationMs(session) / 3600000;
}

function sortedSessionsDescending() {
  return [...state.sessions].sort(
    (left, right) => new Date(right.wakeTime).getTime() - new Date(left.wakeTime).getTime()
  );
}

function sessionById(sessionId) {
  return state.sessions.find((session) => session.id === sessionId) || null;
}

function checklistItemsByCategory(category) {
  return [...state.checklistItems]
    .filter((item) => item.category === category)
    .sort((left, right) => new Date(left.createdAt).getTime() - new Date(right.createdAt).getTime());
}

function selectionKeyByCategory(category) {
  if (category === "positive") {
    return "selectedPositiveIds";
  }
  if (category === "negative") {
    return "selectedNegativeIds";
  }
  return "selectedHabitIds";
}

function selectionIdsForCategory(draft, category) {
  return draft[selectionKeyByCategory(category)] || [];
}

function filteredSessions() {
  const sessions = sortedSessionsDescending();
  const { preset, customStart, customEnd } = state.analyticsFilter;
  if (preset === "all") {
    return sessions;
  }

  const now = new Date();
  let start = null;
  let end = new Date(now);
  end.setHours(23, 59, 59, 999);

  if (preset === "week") {
    start = startOfDay(addDays(now, -6));
  } else if (preset === "month") {
    start = startOfDay(addDays(now, -29));
  } else if (preset === "custom") {
    const first = startOfDay(parseDateValue(customStart));
    const second = startOfDay(parseDateValue(customEnd));
    start = first < second ? first : second;
    end = endOfDay(first < second ? second : first);
  }

  return sessions.filter((session) => {
    const wakeTime = new Date(session.wakeTime);
    return wakeTime >= start && wakeTime <= end;
  });
}

function analyticsSummaryLabel() {
  const { preset, customStart, customEnd } = state.analyticsFilter;
  if (preset === "week") {
    return "Последние 7 дней";
  }
  if (preset === "month") {
    return "Последние 30 дней";
  }
  if (preset === "all") {
    return "За все время";
  }

  const first = parseDateValue(customStart);
  const second = parseDateValue(customEnd);
  const start = first < second ? first : second;
  const end = first < second ? second : first;
  return `${formatShortDate(start)} - ${formatShortDate(end)}`;
}

function metricByKey(metricKey) {
  return METRICS.find((metric) => metric.key === metricKey) || null;
}

function metricPoints(metric, sessions) {
  return [...sessions]
    .sort((left, right) => new Date(left.wakeTime).getTime() - new Date(right.wakeTime).getTime())
    .map((session) => ({
      date: session.wakeTime,
      value: metric.pointValue(session)
    }));
}

function drawAllCharts() {
  const canvases = document.querySelectorAll("canvas[data-metric-key][data-point-source]");
  canvases.forEach((canvas) => {
    const metric = metricByKey(canvas.dataset.metricKey);
    if (!metric) {
      return;
    }

    let points = [];
    try {
      points = JSON.parse(canvas.dataset.pointSource || "[]");
    } catch (error) {
      console.warn("Failed to read chart points", error);
    }

    drawChart(canvas, metric, points, canvas.dataset.chartSize || "mini");
  });
}

function drawChart(canvas, metric, points, size) {
  const context = canvas.getContext("2d");
  const rect = canvas.getBoundingClientRect();
  const width = Math.max(32, Math.floor(rect.width));
  const height = Math.max(32, Math.floor(rect.height));
  const ratio = window.devicePixelRatio || 1;

  canvas.width = width * ratio;
  canvas.height = height * ratio;
  context.setTransform(ratio, 0, 0, ratio, 0, 0);
  context.clearRect(0, 0, width, height);

  const detail = size === "detail";
  const padding = detail
    ? { top: 18, right: 12, bottom: 28, left: 12 }
    : { top: 8, right: 6, bottom: 8, left: 6 };

  const plotWidth = width - padding.left - padding.right;
  const plotHeight = height - padding.top - padding.bottom;

  if (!points.length || plotWidth <= 0 || plotHeight <= 0) {
    context.fillStyle = "rgba(152, 161, 171, 0.78)";
    context.font = detail ? "600 13px sans-serif" : "600 12px sans-serif";
    context.textAlign = "center";
    context.fillText("Нет данных", width / 2, height / 2);
    return;
  }

  const tint = cssVariable(`--${metric.tint}`);
  const [minValue, maxValue] = metric.domain(points);

  if (detail) {
    drawChartGrid(context, width, height, padding, minValue, maxValue, metric);
  }

  const coordinates = points.map((point, index) => {
    const x =
      points.length === 1
        ? padding.left + plotWidth / 2
        : padding.left + (index / (points.length - 1)) * plotWidth;
    const y =
      padding.top +
      plotHeight -
      ((point.value - minValue) / Math.max(0.0001, maxValue - minValue)) * plotHeight;
    return { x, y, point };
  });

  context.beginPath();
  coordinates.forEach((entry, index) => {
    if (index === 0) {
      context.moveTo(entry.x, entry.y);
    } else {
      context.lineTo(entry.x, entry.y);
    }
  });

  const fillPath = new Path2D();
  coordinates.forEach((entry, index) => {
    if (index === 0) {
      fillPath.moveTo(entry.x, entry.y);
    } else {
      fillPath.lineTo(entry.x, entry.y);
    }
  });
  fillPath.lineTo(coordinates[coordinates.length - 1].x, padding.top + plotHeight);
  fillPath.lineTo(coordinates[0].x, padding.top + plotHeight);
  fillPath.closePath();

  const gradient = context.createLinearGradient(0, padding.top, 0, padding.top + plotHeight);
  gradient.addColorStop(0, withAlpha(tint, 0.28));
  gradient.addColorStop(1, withAlpha(tint, 0));
  context.fillStyle = gradient;
  context.fill(fillPath);

  context.lineWidth = detail ? 3 : 2.5;
  context.lineCap = "round";
  context.lineJoin = "round";
  context.strokeStyle = tint;
  context.stroke();

  if (detail) {
    coordinates.forEach((entry) => {
      context.beginPath();
      context.arc(entry.x, entry.y, 4, 0, Math.PI * 2);
      context.fillStyle = tint;
      context.fill();
      context.beginPath();
      context.arc(entry.x, entry.y, 2, 0, Math.PI * 2);
      context.fillStyle = "#11161b";
      context.fill();
    });

    drawChartFooters(context, width, height, padding, points);
  }
}

function drawChartGrid(context, width, height, padding, minValue, maxValue, metric) {
  const plotBottom = height - padding.bottom;
  const plotTop = padding.top;
  const left = padding.left;
  const right = width - padding.right;

  context.strokeStyle = "rgba(255,255,255,0.08)";
  context.lineWidth = 1;

  [0, 0.5, 1].forEach((ratio) => {
    const y = plotBottom - ratio * (plotBottom - plotTop);
    context.beginPath();
    context.moveTo(left, y);
    context.lineTo(right, y);
    context.stroke();

    const value = minValue + ratio * (maxValue - minValue);
    context.fillStyle = "rgba(152,161,171,0.8)";
    context.font = "600 11px sans-serif";
    context.textAlign = "left";
    context.fillText(metric.label(value), left, y - 6);
  });
}

function drawChartFooters(context, width, height, padding, points) {
  if (!points.length) {
    return;
  }

  const first = points[0];
  const last = points[points.length - 1];
  context.fillStyle = "rgba(152,161,171,0.86)";
  context.font = "600 11px sans-serif";
  context.textAlign = "left";
  context.fillText(formatShortDate(new Date(first.date)), padding.left, height - 10);
  context.textAlign = "right";
  context.fillText(formatShortDate(new Date(last.date)), width - padding.right, height - 10);
}

function registerServiceWorker() {
  if (!("serviceWorker" in navigator)) {
    return;
  }

  navigator.serviceWorker.register("./sw.js").catch((error) => {
    console.warn("Failed to register service worker", error);
  });
}

function showToast(message) {
  window.clearTimeout(toastTimer);
  state.toast = message;
  renderApp();
  toastTimer = window.setTimeout(() => {
    state.toast = "";
    renderApp();
  }, 2200);
}

function uid() {
  if (window.crypto && typeof window.crypto.randomUUID === "function") {
    return window.crypto.randomUUID();
  }

  return `id-${Date.now()}-${Math.random().toString(16).slice(2)}`;
}

function parseDateTimeValue(value) {
  const parsed = new Date(value);
  return Number.isNaN(parsed.getTime()) ? null : parsed;
}

function parseDateValue(value) {
  const [year, month, day] = value.split("-").map(Number);
  const parsed = new Date(year, month - 1, day, 0, 0, 0, 0);
  return Number.isNaN(parsed.getTime()) ? new Date() : parsed;
}

function toDateTimeInputValue(date) {
  const year = date.getFullYear();
  const month = pad(date.getMonth() + 1);
  const day = pad(date.getDate());
  const hours = pad(date.getHours());
  const minutes = pad(date.getMinutes());
  return `${year}-${month}-${day}T${hours}:${minutes}`;
}

function toDateInputValue(date) {
  const year = date.getFullYear();
  const month = pad(date.getMonth() + 1);
  const day = pad(date.getDate());
  return `${year}-${month}-${day}`;
}

function pad(value) {
  return String(value).padStart(2, "0");
}

function formatDuration(milliseconds) {
  const totalMinutes = Math.max(0, Math.round(milliseconds / 60000));
  const hours = Math.floor(totalMinutes / 60);
  const minutes = totalMinutes % 60;

  if (hours > 0 && minutes > 0) {
    return `${hours} ч ${minutes} мин`;
  }
  if (hours > 0) {
    return `${hours} ч`;
  }
  return `${minutes} мин`;
}

function formatHoursShort(hours) {
  return formatDuration(hours * 3600000);
}

function formatTime(date) {
  if (!(date instanceof Date) || Number.isNaN(date.getTime())) {
    return "--:--";
  }

  return new Intl.DateTimeFormat("ru-RU", {
    hour: "2-digit",
    minute: "2-digit"
  }).format(date);
}

function formatSessionDate(date) {
  if (!(date instanceof Date) || Number.isNaN(date.getTime())) {
    return "";
  }

  const raw = new Intl.DateTimeFormat("ru-RU", {
    day: "numeric",
    month: "long",
    weekday: "long"
  }).format(date);
  return raw.charAt(0).toUpperCase() + raw.slice(1);
}

function formatShortDate(date) {
  return new Intl.DateTimeFormat("ru-RU", {
    day: "numeric",
    month: "short"
  }).format(date);
}

function formatCompact(value) {
  const rounded = Math.round(value * 10) / 10;
  return Number.isInteger(rounded) ? String(rounded) : rounded.toFixed(1).replace(".", ",");
}

function average(values) {
  if (!values.length) {
    return null;
  }
  return values.reduce((sum, value) => sum + value, 0) / values.length;
}

function hourValue(date) {
  return date.getHours() + date.getMinutes() / 60;
}

function formatHourValue(value) {
  const minutesInDay = 24 * 60;
  let totalMinutes = Math.round(value * 60) % minutesInDay;
  if (totalMinutes < 0) {
    totalMinutes += minutesInDay;
  }
  const hours = Math.floor(totalMinutes / 60);
  const minutes = totalMinutes % 60;
  return `${pad(hours)}:${pad(minutes)}`;
}

function circularAverageHour(dates) {
  if (!dates.length) {
    return null;
  }

  const vectors = dates.map((date) => {
    const seconds = hourValue(date) * 3600;
    const angle = (2 * Math.PI * seconds) / (24 * 3600);
    return { x: Math.cos(angle), y: Math.sin(angle) };
  });

  const meanX = vectors.reduce((sum, vector) => sum + vector.x, 0) / vectors.length;
  const meanY = vectors.reduce((sum, vector) => sum + vector.y, 0) / vectors.length;
  let angle = Math.atan2(meanY, meanX);
  if (angle < 0) {
    angle += Math.PI * 2;
  }
  return (angle / (Math.PI * 2)) * 24;
}

function addDays(date, days) {
  const copy = new Date(date);
  copy.setDate(copy.getDate() + days);
  return copy;
}

function startOfDay(date) {
  const copy = new Date(date);
  copy.setHours(0, 0, 0, 0);
  return copy;
}

function endOfDay(date) {
  const copy = new Date(date);
  copy.setHours(23, 59, 59, 999);
  return copy;
}

function clamp(value, min, max) {
  return Math.min(max, Math.max(min, value));
}

function maxPointValue(points) {
  return points.reduce((maxValue, point) => Math.max(maxValue, point.value), 0);
}

function cssVariable(name) {
  return getComputedStyle(document.documentElement).getPropertyValue(name).trim();
}

function withAlpha(hexColor, alpha) {
  const clean = hexColor.replace("#", "");
  const normalized =
    clean.length === 3
      ? clean
          .split("")
          .map((character) => character + character)
          .join("")
      : clean;

  const red = parseInt(normalized.slice(0, 2), 16);
  const green = parseInt(normalized.slice(2, 4), 16);
  const blue = parseInt(normalized.slice(4, 6), 16);
  return `rgba(${red}, ${green}, ${blue}, ${alpha})`;
}

function normalizeText(value) {
  return value.trim().replace(/\s+/g, " ").toLocaleLowerCase("ru-RU");
}

function escapeHtml(value) {
  return String(value)
    .replaceAll("&", "&amp;")
    .replaceAll("<", "&lt;")
    .replaceAll(">", "&gt;")
    .replaceAll('"', "&quot;")
    .replaceAll("'", "&#39;");
}

function escapeAttribute(value) {
  return escapeHtml(value);
}
