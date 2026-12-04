// Imagens pendentes: todas as perguntas com a imagem provisória, de todas as fichas, numa só lista.
// Fluxo rápido: copiar a descrição → gerar a imagem fora (ex.: Gemini) → «Copiar imagem» → clicar na linha e colar (Cmd+V).
// Também aceita arrastar um ficheiro, escolher um ficheiro ou gerar com a Pollinations.
// Cada imagem é enviada e a ficha é gravada logo como rascunho (sem publicar); com todas prontas, «Publicar» fica disponível.
(() => {
  'use strict';
  const A = window.A, $ = A.$, esc = A.esc;
  const P = A.pending = {};

  // items: [{ id, data (admin_get_worksheet), content, rows: [{ qid, prompt, req, path, state, error }], queue, publishing }]
  let items = null, loading = false, selected = null; // selected = 'wsId|qid'
  const key = (wsId, qid) => `${wsId}|${qid}`;

  // ---------- Carregar ----------
  // Só abre as fichas que têm imagens (o resumo diz quantas), para não descarregar todas.
  async function candidates() {
    try {
      const digests = (await A.rpc('admin_worksheet_digests')) || [];
      return digests.filter((d) => d.status !== 'archived' && d.imageCount > 0).map((d) => d.id);
    } catch (e) {
      if (e.code !== 'MIGRATION_MISSING') throw e;
      return A.state.worksheets.filter((w) => w.status !== 'archived').map((w) => w.id);
    }
  }

  async function mapLimit(list, limit, fn) {
    const out = new Array(list.length);
    let next = 0;
    await Promise.all(Array.from({ length: Math.min(limit, list.length) }, async () => {
      while (next < list.length) { const i = next++; out[i] = await fn(list[i], i); }
    }));
    return out;
  }

  P.load = async () => {
    if (loading) return;
    loading = true;
    render();
    try {
      const ids = await candidates();
      const found = await mapLimit(ids, 4, async (id) => {
        const data = await A.rpc('admin_get_worksheet', { p_id: id });
        const content = data && data.latest && data.latest.content;
        const rows = ((content && content.questions) || []).filter((q) => A.isPlaceholderImage(q.image))
          .map((q) => ({ qid: q.id, prompt: q.prompt, req: q.imageRequest || null, path: null, state: 'pending', error: '' }));
        return rows.length ? { id, data, content: JSON.parse(JSON.stringify(content)), rows, queue: Promise.resolve(), publishing: false } : null;
      });
      items = found.filter(Boolean).sort((a, b) => subjectName(a).localeCompare(subjectName(b), 'pt')
        || a.data.latest.schoolYear - b.data.latest.schoolYear || a.data.title.localeCompare(b.data.title, 'pt'));
      if (!findRow(selected)) selected = firstPending();
    } catch (e) {
      A.fail(e);
    } finally {
      loading = false;
      render();
    }
  };

  const subjectName = (it) => A.subject(it.data.subjectId)?.name || '';
  const pendingCount = () => (items || []).reduce((n, it) => n + it.rows.filter((r) => r.state !== 'done').length, 0);
  function findRow(k) {
    if (!k || !items) return null;
    const [wsId, qid] = k.split('|');
    const it = items.find((x) => x.id === wsId);
    const row = it && it.rows.find((r) => r.qid === qid);
    return row ? { it, row } : null;
  }
  function firstPending(after = null) {
    if (!items) return null;
    const all = items.flatMap((it) => it.rows.map((r) => ({ k: key(it.id, r.qid), r })));
    const start = after ? all.findIndex((x) => x.k === after) + 1 : 0;
    const hit = all.slice(start).find((x) => x.r.state === 'pending') || all.find((x) => x.r.state === 'pending');
    return hit ? hit.k : null;
  }

  // ---------- Ecrã ----------
  function render() {
    const box = $('pendingBox');
    if (!box) return;
    const count = $('pendingCount');
    if (count) { const n = pendingCount(); count.textContent = n; count.hidden = !items || !n; }
    if (!items) { box.innerHTML = `<div class="empty">${loading ? 'A procurar imagens provisórias…' : ''}</div>`; return; }
    const n = pendingCount();
    const head = `<div class="row" style="margin-bottom:12px">
      <span class="badge ${n ? 'warn' : 'ok'}">${n ? `${n} imagem(ns) por criar em ${items.filter((it) => it.rows.some((r) => r.state !== 'done')).length} ficha(s)` : 'Nenhuma imagem provisória ✓'}</span>
      <button class="sm secondary" data-act="reload" ${loading ? 'disabled' : ''}>${loading ? 'A atualizar…' : '↻ Atualizar'}</button></div>`;
    if (!items.length) { box.innerHTML = head + '<div class="empty">Não há perguntas com imagem provisória.</div>'; return; }
    box.innerHTML = head + `<div class="ws-list">${items.map(card).join('')}</div>`;
  }

  function card(it) {
    const d = it.data, l = d.latest;
    const left = it.rows.filter((r) => r.state !== 'done').length;
    const published = !!(l && l.publishedAt) || it.published;
    return `<div class="ws pi-card">
      <div>
        <div class="title" data-act="open" data-ws="${esc(it.id)}">${esc(d.title)}</div>
        <div class="meta">${esc(subjectName(it))} • ${l.schoolYear}.º Ano • v${l.versionNumber}</div>
        <div class="pi-rows">${it.rows.map((r) => row(it, r)).join('')}</div>
      </div>
      <div class="actions">
        ${left ? `<span class="badge warn">${left} por criar</span>`
          : published ? '<span class="badge ok">Publicada ✓</span>'
          : `<button class="sm success" data-act="publish" data-ws="${esc(it.id)}" ${it.publishing ? 'disabled' : ''}>${it.publishing ? 'A publicar…' : 'Publicar ficha'}</button>`}
        <button class="sm secondary" data-act="open" data-ws="${esc(it.id)}">Abrir ficha</button>
      </div>
    </div>`;
  }

  function row(it, r) {
    const k = key(it.id, r.qid), sel = k === selected;
    const thumb = r.path ? `<img src="${esc(A.imageUrl(r.path))}" alt="">` : `<span>${r.state === 'busy' ? '⏳' : '🖼'}</span>`;
    const status = r.state === 'busy' ? '<span class="badge grey">A enviar e gravar…</span>'
      : r.state === 'done' ? '<span class="badge ok">Gravada ✓</span>'
      : sel ? '<span class="badge warn">Selecionada: cola a imagem (Cmd+V) ou arrasta um ficheiro</span>' : '';
    return `<div class="pi-row ${sel ? 'sel' : ''} ${r.state}" data-ws="${esc(it.id)}" data-q="${esc(r.qid)}" tabindex="0">
      <div class="pi-thumb">${thumb}</div>
      <div class="pi-main">
        <div class="small"><b>${esc(r.qid)}</b> · ${esc(r.prompt)}</div>
        ${r.req ? `<div class="small muted">📝 ${esc(r.req.description)}</div>` : '<div class="small muted">Sem descrição de imagem.</div>'}
        <div class="row">${status}${r.error ? `<span class="badge err">${esc(r.error)}</span>` : ''}</div>
      </div>
      <div class="pi-acts">
        ${r.req ? '<button class="sm secondary" data-act="copy">📋 Copiar descrição</button>' : ''}
        ${r.req && A.images.ready() ? '<button class="sm secondary" data-act="ai">✨ Gerar com IA</button>' : ''}
        <label class="sm secondary btn-file">Escolher ficheiro<input type="file" data-act="file" accept="image/png,image/jpeg,image/webp,image/gif" hidden></label>
      </div>
    </div>`;
  }

  function select(k, scroll = false) {
    selected = k;
    render();
    if (!k) return;
    const [wsId, qid] = k.split('|');
    const el = document.querySelector(`.pi-row[data-ws="${CSS.escape(wsId)}"][data-q="${CSS.escape(qid)}"]`);
    if (el) { el.focus({ preventScroll: true }); if (scroll) el.scrollIntoView({ block: 'center', behavior: 'smooth' }); }
  }

  // ---------- Aplicar uma imagem ----------
  // Por ficha, uma gravação de cada vez (colagens rápidas seguidas não se atropelam).
  function apply(wsId, qid, file) {
    const hit = findRow(key(wsId, qid));
    if (!hit) return;
    const { it, row: r } = hit;
    if (!A.IMAGE_TYPES[file.type]) { A.toast('warn', 'Isso não é uma imagem PNG, JPEG, WebP ou GIF.'); return; }
    r.state = 'busy'; r.error = '';
    // Passa logo à próxima pendente, para continuar a colar enquanto esta grava.
    if (selected === key(wsId, qid)) select(firstPending(selected), true); else render();
    it.queue = it.queue.then(() => save(it, r, file)).catch(() => {});
  }

  async function save(it, r, file) {
    const d = it.data, l = d.latest;
    const q = it.content.questions.find((x) => x.id === r.qid);
    const before = JSON.stringify(q);
    try {
      const base = A.questionImageBase({ subject: subjectName(it), year: l.schoolYear, title: d.title, questionId: r.qid });
      const path = await A.uploadImage(file, base);
      const alt = (q.imageRequest && q.imageRequest.alt) || (q.image && q.image.alt) || '';
      q.image = { path, ...(alt ? { alt } : {}) };
      delete q.imageRequest; // a imagem verdadeira já existe (a descrição fica nesta lista, para trocar se for preciso)
      await A.rpc('admin_save_worksheet', {
        p_worksheet_id: it.id, p_subject_id: d.subjectId, p_school_year: Number(l.schoolYear),
        p_topic_ids: l.topicIds, p_title: d.title, p_content: A.cleanContent(it.content), p_publish: false,
      });
      r.path = path; r.state = 'done';
    } catch (e) {
      Object.keys(q).forEach((k) => delete q[k]);
      Object.assign(q, JSON.parse(before));
      r.state = r.path ? 'done' : 'pending';
      r.error = e.message || String(e);
      A.fail(e);
    }
    render();
  }

  async function publish(it) {
    if (!confirm(`Publicar «${it.data.title}»?\n\nPassa a estar visível para os responsáveis.`)) return;
    const d = it.data, l = d.latest;
    it.publishing = true; render();
    try {
      await it.queue;
      await A.rpc('admin_save_worksheet', {
        p_worksheet_id: it.id, p_subject_id: d.subjectId, p_school_year: Number(l.schoolYear),
        p_topic_ids: l.topicIds, p_title: d.title, p_content: A.cleanContent(it.content), p_publish: true,
      });
      it.published = true;
      A.toast('ok', `«${esc(d.title)}» publicada ✓`);
      A.app.reload({ catalogue: false });
    } catch (e) { A.fail(e); }
    it.publishing = false; render();
  }

  async function generate(wsId, qid, btn) {
    const hit = findRow(key(wsId, qid));
    if (!hit || !hit.row.req) return;
    btn.disabled = true; btn.textContent = 'A gerar…';
    try {
      const blob = await A.images.generate(A.imageStylePrompt(hit.row.req.description, hit.it.data.latest.schoolYear));
      apply(wsId, qid, blob);
    } catch (e) { A.fail(e); btn.disabled = false; btn.textContent = '✨ Gerar com IA'; }
  }

  const imageFrom = (list) => [...(list || [])].find((f) => f && /^image\//.test(f.type)) || null;
  const active = () => !$('tab-pending').hidden;

  P.render = () => { if (!items && !loading) P.load(); else render(); };

  P.init = () => {
    const box = $('pendingBox');
    box.addEventListener('click', (ev) => {
      const el = ev.target.closest('[data-act]');
      const rowEl = ev.target.closest('.pi-row');
      if (rowEl && !el) { select(key(rowEl.dataset.ws, rowEl.dataset.q)); return; }
      if (!el) return;
      const act = el.dataset.act;
      if (act === 'reload') { P.load(); return; }
      if (act === 'open') { items = null; A.editor.open(el.dataset.ws, { returnTo: 'pending' }).then(() => A.app.sync()); return; }
      if (act === 'publish') { const it = items.find((x) => x.id === el.dataset.ws); if (it) publish(it); return; }
      if (!rowEl) return;
      const { ws, q } = rowEl.dataset, hit = findRow(key(ws, q));
      if (act === 'copy' && hit) {
        A.copy(A.imageStylePrompt(hit.row.req.description, hit.it.data.latest.schoolYear), el, 'Copiado ✓');
        if (selected !== key(ws, q)) { selected = key(ws, q); setTimeout(render, 1700); }
        return;
      }
      if (act === 'ai') generate(ws, q, el);
    });
    box.addEventListener('change', (ev) => {
      const input = ev.target.closest('input[data-act=file]');
      const rowEl = input && input.closest('.pi-row');
      if (!rowEl) return;
      const file = imageFrom(input.files);
      if (file) apply(rowEl.dataset.ws, rowEl.dataset.q, file);
      input.value = '';
    });
    box.addEventListener('dragover', (ev) => {
      const rowEl = ev.target.closest('.pi-row');
      if (!rowEl) return;
      ev.preventDefault();
      rowEl.classList.add('drop');
    });
    box.addEventListener('dragleave', (ev) => { const rowEl = ev.target.closest('.pi-row'); if (rowEl) rowEl.classList.remove('drop'); });
    box.addEventListener('drop', (ev) => {
      const rowEl = ev.target.closest('.pi-row');
      if (!rowEl) return;
      ev.preventDefault();
      rowEl.classList.remove('drop');
      const file = imageFrom(ev.dataTransfer && ev.dataTransfer.files);
      if (file) apply(rowEl.dataset.ws, rowEl.dataset.q, file);
      else A.toast('warn', 'Arrasta um ficheiro de imagem.');
    });
    // Colar (Cmd+V / Ctrl+V) em qualquer sítio deste ecrã: vai para a linha selecionada.
    document.addEventListener('paste', (ev) => {
      if (!active() || !items) return;
      if (ev.target.closest && ev.target.closest('input, textarea, [contenteditable]')) return;
      const file = imageFrom(ev.clipboardData && ev.clipboardData.files)
        || imageFrom([...((ev.clipboardData && ev.clipboardData.items) || [])].filter((i) => i.kind === 'file').map((i) => i.getAsFile()));
      if (!file) { A.toast('warn', 'A área de transferência não tem uma imagem. No Gemini, usa «Copiar imagem».'); return; }
      ev.preventDefault();
      const target = findRow(selected) ? selected : firstPending();
      if (!target) { A.toast('warn', 'Seleciona primeiro a pergunta (clica na linha).'); return; }
      const [ws, q] = target.split('|');
      apply(ws, q, file);
    });
  };
})();
