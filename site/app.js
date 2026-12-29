'use strict';
(() => {
  const data = window.reviewData;
  const $ = (id) => document.getElementById(id);
  const CHECKS = { PermanentAdmin: 'Permanent admin', StaleAccount: 'Stale account', MissingMfa: 'Missing MFA' };
  const DECISIONS = {
    fix: { label: 'Fix it', short: 'To fix', help: 'Follow the suggestion' },
    accept: { label: 'Accept the risk', short: 'Risk accepted', help: 'For now, with a reason' },
    dismiss: { label: 'Not an issue', short: 'Not an issue', help: 'The finding is wrong here' },
  };
  const RANK = { High: 3, Medium: 2, Low: 1 };
  const DAY = 86400000;

  // Text only ever reaches the page through textContent, so names from a tenant cannot add markup.
  function el(tag, props = {}, ...children) {
    const node = document.createElement(tag);
    for (const [key, value] of Object.entries(props)) {
      if (value === undefined || value === null || value === false) continue;
      if (key in node) node[key] = value;
      else node.setAttribute(key, value === true ? '' : value);
    }
    node.append(...children.filter((child) => child !== null && child !== undefined));
    return node;
  }

  // --- decisions, kept in this browser -------------------------------------------------------------
  const KEY = `entra-access-review:${data.id || data.company}`;
  let saved = {};
  let storageWorks = true;
  try { saved = JSON.parse(localStorage.getItem(KEY)) || {}; } catch { storageWorks = false; }
  const store = () => {
    try { localStorage.setItem(KEY, JSON.stringify(saved)); } catch { storageWorks = false; }
  };
  const isoDay = (date) => new Date(date.getTime() - date.getTimezoneOffset() * 60000).toISOString().slice(0, 10);
  const today = () => isoDay(new Date());
  const exceptions = new Map(data.exceptions.map((item) => [item.principalId, item.reason]));

  // Saved data can be damaged or from an older version. Then the account needs a new decision.
  const isValid = (d) => Boolean(d) && Object.hasOwn(DECISIONS, d.decision) && !Number.isNaN(Date.parse(d.decidedAt))
    && (d.decision !== 'accept' || !Number.isNaN(Date.parse(d.expires)));

  function decisionFor(id) {
    if (isValid(saved[id])) return { ...saved[id], expired: saved[id].decision === 'accept' && saved[id].expires < today() };
    if (exceptions.has(id)) return { decision: 'accept', note: exceptions.get(id), standing: true };
    return null;
  }
  const isDecided = (id) => { const d = decisionFor(id); return Boolean(d) && !d.expired; };

  // --- checks: what the licence allows, and which ones are switched on --------------------------------
  // A real review has one licence. The mock review can preview what each licence would show.
  let licence = data.demo ? 'P2' : data.licence;
  const on = new Set(Object.keys(CHECKS));

  // A check that could not run is not the same as zero findings, so it is locked with the reason.
  function lockReason(check) {
    const ran = (data.checks || []).find((c) => c.check === check);
    if (ran && ran.status !== 'Done') return ran.reason;
    return data.demo && licence === 'Free' && check === 'StaleAccount' ? 'Sign-in dates need Entra ID P1 or P2.' : null;
  }
  const isOn = (check) => on.has(check) && !lockReason(check);
  const perUserMfa = () => data.demo && licence === 'Free';
  const findingsFor = (check) => data.findings.filter((f) => f.check === check && !(f.reportOnly && perUserMfa()));

  // --- one entry per account, riskiest first -------------------------------------------------------
  let accounts = [];
  let hasDates = true;
  function build() {
    const findings = Object.keys(CHECKS).filter(isOn).flatMap(findingsFor);
    hasDates = !lockReason('StaleAccount') || (!data.demo && Object.values(data.principals).some((p) => p.lastSuccess));
    accounts = Object.entries(data.principals).map(([id, info]) => {
      const own = findings.filter((f) => f.principalId === id).sort((a, b) => RANK[b.severity] - RANK[a.severity]);
      return { id, ...info, displayName: info.displayName || info.userPrincipalName || id, findings: own, severity: own[0]?.severity };
    }).filter((a) => a.findings.length).sort((a, b) => RANK[b.severity] - RANK[a.severity]
      || b.findings.length - a.findings.length || a.displayName.localeCompare(b.displayName));
  }

  const kind = (a) => a.jobTitle || { group: 'Group', servicePrincipal: 'App (service principal)' }[a.type] || '';
  const problems = (a) => [...new Set(a.findings.map((f) => (f.check === 'StaleAccount' && a.findings.length > 1 ? 'Stale' : CHECKS[f.check])))].join(', ');
  const longDate = (iso) => new Intl.DateTimeFormat('en-GB', { day: 'numeric', month: 'short', year: 'numeric' }).format(new Date(iso));
  const count = (n, one, many) => `${n} ${n === 1 ? one : many}`;

  function visible() {
    const text = $('search').value.trim().toLowerCase();
    return accounts.filter((a) => {
      if ($('status').value && ($('status').value === 'done') !== isDecided(a.id)) return false;
      return !text || [a.displayName, a.userPrincipalName, kind(a), ...a.roles.map((r) => r.role)].join(' ').toLowerCase().includes(text);
    });
  }
  const selectedId = () => accounts.find((a) => a.id === location.hash.slice(1))?.id;

  // --- the sign-in strip: the last 12 months, on the same scale for every account -------------------
  const SPAN = 365;
  const now = new Date(data.reviewDate).getTime();
  const daysAgo = (iso) => Math.floor((now - new Date(iso).getTime()) / DAY);
  const at = (days) => `${100 - (Math.min(Math.max(days, 0), SPAN) / SPAN) * 100}%`;
  function place(node, from, to) {
    node.style.left = at(from);
    if (to !== undefined) node.style.right = `${100 - parseFloat(at(to))}%`;
    return node;
  }
  function gap(a) {
    if (a.type !== 'user') return { text: { group: 'Group', servicePrincipal: 'App' }[a.type] || '' };
    if (!hasDates || (lockReason('StaleAccount') && !a.lastSuccess)) return { text: 'No data' };
    const from = a.lastSuccess || a.created;
    return { days: daysAgo(from), text: a.lastSuccess ? count(daysAgo(from), 'day', 'days') : 'Never' };
  }
  // Red follows the finding, so the strip never disagrees with the checks.
  const isLate = (a) => a.findings.some((f) => f.check === 'StaleAccount');
  function strip(a) {
    const { days, text } = gap(a);
    const track = el('span', { className: 'track', 'aria-hidden': 'true' }, ...monthStarts.map((start) => place(el('i', { className: 'tick' }), Math.floor((now - start) / DAY))));
    if (days !== undefined) {
      const late = isLate(a) && data.staleDays;
      track.append(place(el('i', { className: 'run' }), days, late ? Math.min(data.staleDays, days) : 0));
      if (late) track.append(place(el('i', { className: 'overdue' }), Math.min(data.staleDays, days), 0));
      if (days <= SPAN) track.append(place(el('i', { className: a.lastSuccess ? 'punch' : 'punch hollow' }), days));
      if (a.lastAttempt && a.lastAttempt !== a.lastSuccess && daysAgo(a.lastAttempt) <= SPAN) track.append(place(el('i', { className: 'failed' }), daysAgo(a.lastAttempt)));
    }
    return el('span', { className: `strip${isLate(a) ? ' is-late' : ''}` }, track,
      el('span', { className: 'gap' }, days !== undefined && a.lastSuccess ? el('span', { className: 'visually-hidden' }, 'Last sign-in, days ago: ') : null, text));
  }
  const monthStarts = Array.from({ length: 12 }, (_, i) => Date.UTC(new Date(now).getUTCFullYear(), new Date(now).getUTCMonth() - i, 1));
  function months() {
    const marks = [el('span', { className: 'idle' }, 'Idle')];
    for (const start of monthStarts) {
      const label = new Intl.DateTimeFormat('en-GB', { month: 'short', timeZone: 'UTC' }).format(start).slice(0, 3);
      marks.push(place(el('span', { className: 'month' }, label), Math.floor((now - start) / DAY)));
    }
    if (data.staleDays && data.staleDays < SPAN) marks.push(place(el('span', { className: 'limit' }, `${data.staleDays}-day limit`), data.staleDays));
    return marks;
  }

  // --- the queue -----------------------------------------------------------------------------------
  function renderQueue() {
    const left = accounts.filter((a) => !isDecided(a.id)).length;
    $('queue-title').textContent = left ? `${count(left, 'account', 'accounts')} to review`
      : accounts.length ? 'Every account has a decision' : Object.keys(CHECKS).some(isOn) ? 'No accounts flagged' : 'Nothing was checked';
    $('progress').max = accounts.length || 1;
    $('progress').value = accounts.length - left;
    $('reset').disabled = !Object.keys(saved).length;

    const rows = visible();
    $('list').replaceChildren(...rows.map((a) => {
      const decision = decisionFor(a.id);
      const done = isDecided(a.id);
      return el('li', {}, el('a', { className: 'row row-grid', href: `#${a.id}`, 'aria-current': a.id === shownId ? 'true' : null },
        el('span', { className: 'name' }, a.displayName, ' ', el('span', { className: 'who' }, kind(a))),
        el('span', { className: 'why' }, problems(a)),
        hasDates ? strip(a) : null,
        el('span', { className: 'state' }, done
          ? el('span', { className: `verdict verdict-${decision.decision}` }, DECISIONS[decision.decision].short)
          : el('span', { className: `sev sev-${a.severity}` }, a.severity))));
    }));

    $('empty').hidden = rows.length > 0;
    $('axis').hidden = !rows.length;
    $('key').hidden = !rows.length || !hasDates;
    if (!accounts.length) {
      $('empty').replaceChildren(el('p', {}, Object.keys(CHECKS).some(isOn) ? 'The checks that are on found nothing to review.' : Object.keys(CHECKS).every(lockReason) ? 'None of the checks could run. The reasons are above.' : 'Switch on a check to see its accounts.'));
    } else if (!rows.length) {
      const filtered = $('search').value;
      const allDone = !filtered && $('status').value === 'open';
      $('empty').replaceChildren(
        el('h3', {}, allDone ? 'Nothing left to review' : filtered ? 'No accounts match' : 'No decisions yet'),
        el('p', {}, allDone ? 'Export the decisions, or look through them again.' : filtered ? 'Try another search.' : 'Pick an account under “To review” to make the first one.'),
        el('button', { type: 'button', className: 'btn', onclick: () => {
          $('search').value = ''; $('status').value = allDone ? 'done' : filtered ? '' : 'open'; renderQueue();
        } }, allDone ? 'Show decisions' : filtered ? 'Show everything' : 'Show accounts to review'));
    }
  }

  // --- the selected account ------------------------------------------------------------------------
  let shownId;
  function facts(a) {
    const rows = [];
    if (a.type === 'user') {
      rows.push(['Last successful sign-in', !hasDates ? 'Not available' : a.lastSuccess ? longDate(a.lastSuccess) : lockReason('StaleAccount') ? 'Not available' : 'None on record']);
      if (hasDates && a.lastAttempt && a.lastAttempt !== a.lastSuccess) rows.push(['Last attempt', longDate(a.lastAttempt)]);
      rows.push(['MFA', perUserMfa() && !isOn('MissingMfa') ? 'Not read' : a.mfaCapable === null || a.mfaCapable === undefined ? 'Unknown' : a.mfaCapable ? 'Ready to use' : 'Not usable']);
      rows.push(['Created', longDate(a.created)]);
    }
    if (a.roles.length) rows.push([a.roles.length === 1 ? 'Admin role' : 'Admin roles', a.roles.map((r) => r.role).join(', ')]);
    return el('dl', { className: 'facts' }, ...rows.map(([term, value]) => el('div', {}, el('dt', {}, term), el('dd', {}, value))));
  }

  function renderDetail(editing = false) {
    const a = accounts.find((item) => item.id === shownId);
    document.body.classList.toggle('has-selection', Boolean(selectedId()));
    if (!a) return;
    const decision = decisionFor(a.id);
    const back = el('button', { type: 'button', className: 'btn quiet back', onclick: () => {
      history.replaceState(null, '', location.pathname + location.search); renderDetail(); renderQueue(); $('queue').focus();
    } }, 'Back to the list');
    $('detail').replaceChildren(el('div', { className: 'detail-in' }, back,
      el('div', { className: 'who-head' },
        el('div', {}, el('h2', {}, a.displayName), el('p', {}, [kind(a), a.userPrincipalName].filter(Boolean).join(', '))),
        el('span', { className: `sev sev-${a.severity}` }, a.severity)),
      gap(a).days !== undefined ? el('div', { className: 'big-strip' }, el('span', { className: 'months', 'aria-hidden': 'true' }, ...months()), strip(a)) : null,
      el('ul', { className: 'findings' }, ...a.findings.map((f) => el('li', {},
        el('span', {}, el('span', { className: `sev sev-${f.severity}` }, f.severity)),
        el('strong', {}, f.reason), el('span', { className: 'act' }, f.suggestedAction)))),
      facts(a),
      decision && !decision.expired && !editing ? summary(a, decision) : decisionForm(a, decision)));
  }

  function summary(a, d) {
    const next = accounts.find((item) => !isDecided(item.id));
    const when = d.standing ? 'Standing exception for this account.'
      : `Decided ${longDate(d.decidedAt)}${d.expires ? `. Review again on ${longDate(d.expires)}` : ''}.`;
    return el('div', {},
      el('div', { className: 'saved' }, el('p', { className: `verdict verdict-${d.decision}` }, DECISIONS[d.decision].short),
        d.note ? el('p', {}, d.note) : null, el('p', {}, when)),
      el('div', { className: 'form-actions' },
        next ? el('button', { type: 'button', className: 'btn primary', id: 'next', onclick: () => { location.hash = next.id; } }, 'Next account') : null,
        el('button', { type: 'button', className: 'btn', onclick: () => { renderDetail(true); $('detail').querySelector('input').focus(); } }, 'Change decision')));
  }

  function decisionForm(a, old) {
    const note = el('textarea', { id: 'note', maxLength: 500, 'data-error': 'note-error', 'aria-invalid': 'false' });
    note.value = old?.note || '';
    const noteLabel = el('label', { htmlFor: 'note' });
    const tomorrow = isoDay(new Date(Date.now() + DAY));
    const expires = el('input', { type: 'date', id: 'expires', min: tomorrow, 'data-error': 'expires-error', 'aria-invalid': 'false' });
    expires.value = old?.expires && !old.expired ? old.expires : isoDay(new Date(Date.now() + 90 * DAY));
    const expiresField = el('div', { className: 'field' }, el('label', { htmlFor: 'expires' }, 'Review again on'), expires,
      el('p', { className: 'error', id: 'expires-error' }, 'Pick a date after today. An accepted risk always gets a new review.'));
    const rest = el('div', {}, el('div', { className: 'field' }, noteLabel, note,
      el('p', { className: 'error', id: 'note-error' }, 'Write a reason, so the next reviewer can follow the decision.')), expiresField,
    el('div', { className: 'form-actions' }, el('button', { type: 'submit', className: 'btn primary' }, 'Save decision')));

    const checkNote = () => note.setCustomValidity(note.required && note.value && !note.value.trim() ? 'Write a reason' : '');
    const update = () => {
      const choice = form.elements.decision.value;
      rest.hidden = !choice;
      expiresField.hidden = choice !== 'accept';
      expires.required = choice === 'accept';
      expires.disabled = choice !== 'accept';
      note.required = choice !== 'fix';
      noteLabel.textContent = choice === 'fix' ? 'Note (optional)' : 'Reason';
      checkNote();
    };
    const form = el('form', {},
      old?.expired ? el('p', { className: 'saved' }, `The accepted risk ran out on ${longDate(old.expires)}. Decide again.`) : null,
      el('fieldset', {}, el('legend', {}, 'What should happen?'), el('div', { className: 'choices' },
        ...Object.entries(DECISIONS).map(([value, d]) => el('label', { className: 'choice' },
          el('input', { type: 'radio', name: 'decision', value, required: true, checked: old?.decision === value }),
          el('span', {}, el('b', {}, d.label), el('small', {}, d.help)))))),
      rest);
    form.addEventListener('change', update);
    form.addEventListener('submit', (event) => {
      event.preventDefault();
      const decision = form.elements.decision.value;
      saved[a.id] = { decision, note: note.value.trim(), decidedAt: new Date().toISOString(), ...(decision === 'accept' && { expires: expires.value }) };
      store();
      renderQueue();
      renderDetail();
      ($('next') || $('detail')).focus();
      say(storageWorks ? `Decision saved for ${a.displayName}.` : 'This browser blocks storage, so the decision is lost when you close the page.');
    });
    // A reason of only spaces is no reason.
    note.addEventListener('input', checkNote);
    update();
    return form;
  }

  // --- form errors: aria follows :user-invalid -----------------------------------------------------
  const say = (text) => { $('live').textContent = ''; setTimeout(() => { $('live').textContent = text; }, 300); };
  function syncError(field, announce) {
    if (!field.dataset?.error) return;
    const invalid = field.matches(':user-invalid');
    if (invalid && announce && field.getAttribute('aria-invalid') !== 'true') say($(field.dataset.error).textContent);
    field.setAttribute('aria-invalid', String(invalid));
    if (invalid) field.setAttribute('aria-describedby', field.dataset.error);
    else field.removeAttribute('aria-describedby');
  }
  $('detail').addEventListener('blur', (event) => syncError(event.target, true), true);
  $('detail').addEventListener('input', (event) => syncError(event.target));
  $('detail').addEventListener('invalid', (event) => {
    if (!event.target.dataset.error) return;
    event.preventDefault(); // the message is on the page, so skip the browser's bubble
    const first = event.target.form.querySelector('textarea:invalid, input[type=date]:invalid');
    if (event.target === first) first.focus();
    setTimeout(() => syncError(event.target));
  }, true);

  // --- export --------------------------------------------------------------------------------------
  function csvCell(value) {
    let text = String(value ?? '');
    if (/^\s*[=+\-@]|^[\t\r]/.test(text)) text = `'${text}`; // stop Excel from running a name or note as a formula
    return `"${text.replaceAll('"', '""')}"`;
  }
  function exportCsv() {
    const lines = [['Account', 'Sign-in name', 'Problem', 'Severity', 'Finding', 'Suggested action', 'Decision', 'Reason', 'Decided', 'Review again']];
    for (const a of accounts) {
      const d = decisionFor(a.id);
      for (const f of a.findings) {
        lines.push([a.displayName, a.userPrincipalName, CHECKS[f.check], f.severity, f.reason, f.suggestedAction,
          !d ? 'Not decided' : d.expired ? 'Accepted risk ran out' : DECISIONS[d.decision].short, d?.note, d?.decidedAt?.slice(0, 10), d?.expires]);
      }
    }
    const url = URL.createObjectURL(new Blob(['\ufeff' + lines.map((line) => line.map(csvCell).join(',')).join('\r\n')], { type: 'text/csv' }));
    el('a', { href: url, download: `access-review-${data.reviewDate.slice(0, 10)}.csv` }).click();
    setTimeout(() => URL.revokeObjectURL(url), 1000);
    say('CSV exported.');
  }

  // --- start ---------------------------------------------------------------------------------------
  function select() {
    const id = selectedId();
    const moved = Boolean(id) && id !== shownId;
    shownId = id || shownId || accounts.find((a) => !isDecided(a.id))?.id || accounts[0]?.id;
    renderDetail();
    renderQueue();
    if (moved) { $('detail').scrollTop = 0; if (matchMedia('(max-width: 860px)').matches) scrollTo(0, 0); $('detail').focus({ preventScroll: true }); }
  }
  const boxes = Object.entries(CHECKS).map(([check, label]) => {
    const input = el('input', { type: 'checkbox', id: `check-${check}`, checked: true, 'aria-describedby': `note-${check}` });
    const note = el('small', { id: `note-${check}` });
    input.addEventListener('change', () => {
      if (input.checked) on.add(check); else on.delete(check);
      refresh();
      say($('queue-title').textContent);
    });
    $('check-list').append(el('label', { className: 'check' }, input, el('span', {}, el('b', {}, label), note)));
    return { check, input, note };
  });
  function refresh() {
    build();
    for (const { check, input, note } of boxes) {
      const reason = lockReason(check);
      const total = new Set(findingsFor(check).map((f) => f.principalId)).size;
      input.disabled = Boolean(reason);
      input.checked = isOn(check);
      note.textContent = reason ? `Not checked. ${reason}`
        : check === 'MissingMfa' && perUserMfa() && !on.has(check) ? 'Optional. Reads users one by one, with one more permission.'
          : `${count(total, 'account', 'accounts')}`;
    }
    document.body.classList.toggle('no-dates', !hasDates);
    $('scope').textContent = `${data.company}, ${longDate(data.reviewDate)}. ${data.accountsChecked} accounts checked, ${accounts.length} flagged.`;
    $('export').disabled = !accounts.length;
    $('detail').hidden = !accounts.length;
    if (!accounts.some((a) => a.id === shownId)) shownId = undefined;
    select();
  }
  $('mock').hidden = $('preview').hidden = !data.demo;
  $('licence').hidden = data.demo || !licence;
  $('licence').textContent = `This tenant has Entra ID ${licence}`;
  if (data.demo) document.title = 'Mock: Entra access review';
  $('preview-licence').value = 'P2'; // browsers restore old form values on reload
  $('preview-licence').addEventListener('change', () => {
    licence = $('preview-licence').value;
    // The free tenant needs an extra permission for MFA, so that check waits for a choice.
    for (const check of Object.keys(CHECKS)) on.add(check);
    if (perUserMfa()) on.delete('MissingMfa');
    refresh();
    say(`Entra ID ${licence}. ${$('queue-title').textContent}.`);
  });

  const root = document.documentElement;
  const setTheme = (theme) => {
    root.dataset.theme = theme;
    $('theme').textContent = theme === 'light' ? 'Dark theme' : 'Light theme';
  };
  let theme = 'dark';
  try { theme = localStorage.getItem('entra-access-review-theme') === 'light' ? 'light' : 'dark'; } catch { /* storage is blocked */ }
  setTheme(theme);
  $('theme').addEventListener('click', () => {
    setTheme(root.dataset.theme === 'light' ? 'dark' : 'light');
    try { localStorage.setItem('entra-access-review-theme', root.dataset.theme); } catch { /* lasts until the page closes */ }
  });
  $('demo-note').hidden = !data.demo;
  $('months').append(...months());
  $('search').addEventListener('input', renderQueue);
  $('status').addEventListener('change', renderQueue);
  $('export').addEventListener('click', exportCsv);
  $('reset').addEventListener('click', () => {
    if (!confirm(`Clear ${count(Object.keys(saved).length, 'decision', 'decisions')}? This cannot be undone.`)) return;
    saved = {}; store(); renderDetail(); renderQueue(); say('Decisions cleared.');
  });
  addEventListener('hashchange', select);
  refresh();
})();
