// Editor de fichas: dados gerais, temas, perguntas (escolha múltipla, verdadeiro/falso, aberta), IA, JSON e publicação.
(() => {
  'use strict';
  const A = window.A, $ = A.$, esc = A.esc;
  const E = A.editor = {};
  let ed = null;

  const clone = (x) => JSON.parse(JSON.stringify(x));
  // JSON com chaves ordenadas: a base (jsonb) não preserva a ordem das chaves.
  const stable = (v) => Array.isArray(v) ? `[${v.map(stable).join(',')}]`
    : v && typeof v === 'object' ? `{${Object.keys(v).sort().map((k) => JSON.stringify(k) + ':' + stable(v[k])).join(',')}}`
    : JSON.stringify(v);
  const letter = (j) => String.fromCharCode(65 + j);

  E.isDirty = () => !!(ed && ed.dirty);
  // Para as rotas: id da ficha aberta («nova» se ainda não foi gravada), ou null.
  E.currentId = () => (ed ? ed.id || 'nova' : null);
  // Parâmetros da ficha nova pré-preenchida (ficam no endereço para sobreviver a um recarregar).
  E.query = () => (ed && !ed.id ? ed.query || '' : '');
  // Fecha sem perguntar (a confirmação já foi feita pelo router).
  E.discard = () => { ed = null; A.worksheets.closeEditor(); };

  // ---------- Abrir / fechar ----------
  E.open = async (id, opts = {}) => {
    if (!opts.force && ed && ed.dirty && !confirm('Há alterações por gravar nesta ficha. Descartar?')) return;
    A.app.showTab('worksheets');
    let data = null;
    if (id) {
      try { data = await A.rpc('admin_get_worksheet', { p_id: id }); }
      catch (e) { A.fail(e); return; }
      if (!data) { A.toast('err', 'Ficha não encontrada.'); return; }
    }
    const listItem = id ? A.state.worksheets.find((w) => w.id === id) : null;
    const latest = data && data.latest;
    // Ficha nova pré-preenchida (ex.: «+ Ficha» num conteúdo da Cobertura).
    const pre = !id && opts.prefill ? opts.prefill : null;
    ed = {
      id, data, listItem,
      returnTo: opts.returnTo || null,
      query: opts.query || '',
      tier: pre?.tier || 'premium', // só para fichas novas; aplicado depois de gravar
      title: data ? data.title : (pre?.title || ''),
      subjectId: data ? data.subjectId : (pre?.subjectId || $('fSubject').value || A.state.subjects[0]?.id || ''),
      year: latest ? latest.schoolYear : (pre?.year || Number($('fYear').value) || 1),
      topicIds: new Set(latest ? latest.topicIds : pre ? pre.topicIds : ($('fTopic').value ? [$('fTopic').value] : [])),
      // «Publicar e criar outra»: a ficha nova herda as instruções e o texto da anterior.
      content: latest ? clone(latest.content) : { instructions: opts.carry?.instructions || '', ...(opts.carry?.text ? { text: opts.carry.text } : {}), questions: [] },
      dirty: false,
      ui: { ai: !id, json: false, preview: false, text: !!(latest ? latest.content.text : opts.carry?.text) },
      focusQuestionId: opts.focusQuestionId || null,
      // Conteúdos da grade (só admin; não versionados).
      contentIds: new Set(id ? A.state.contents.filter((c) => c.worksheetIds.includes(id)).map((c) => c.id) : (pre?.contentIds || [])),
    };
    // Numa ficha nova nada está gravado: os conteúdos pré-marcados também têm de ser gravados.
    ed.originalContents = id ? [...ed.contentIds].sort().join(',') : '';
    if (!Array.isArray(ed.content.questions)) ed.content.questions = [];
    ed.original = stable(ed.content);
    ed.originalMeta = stable({ y: ed.year, t: [...ed.topicIds].sort() });
    render();
  };

  function close() {
    if (ed && ed.dirty && !confirm('Há alterações por gravar nesta ficha. Descartar?')) return;
    const back = ed && ed.returnTo;
    ed = null;
    A.worksheets.closeEditor();
    if (back) A.app.showTab(back);
  }

  const hasPublished = () => !!(ed.data && ed.data.versions.some((v) => v.publishedAt));
  const latestPublished = () => !!(ed.data && ed.data.latest && ed.data.latest.publishedAt);
  const contentChanged = () => stable(ed.content) !== ed.original
    || stable({ y: ed.year, t: [...ed.topicIds].sort() }) !== ed.originalMeta;

  // ---------- Render ----------
  function render() {
    const view = $('wsEditorView');
    $('wsListView').hidden = true;
    view.hidden = false;
    const d = ed.data, li = ed.listItem;
    const statusBadge = !d ? '<span class="badge">Nova</span>'
      : ({ published: '<span class="badge ok">Publicada</span>', draft: '<span class="badge warn">Rascunho</span>', archived: '<span class="badge grey">Arquivada</span>' })[d.status] || '';
    view.innerHTML = `
      <div class="page-head">
        <button class="ghost" data-act="back">← ${ed.returnTo === 'coverage' ? 'Cobertura' : 'Fichas'}</button>
        <h2>${d ? 'Editar ficha' : 'Nova ficha'}</h2> ${statusBadge}
        ${d && d.isSample ? '<span class="badge grey">Exemplo</span>' : ''}
        ${!d ? (ed.tier === 'free'
            ? '<button class="badge ok" data-act="tier-new" title="Ficha nova Free. Clica para mudar para Premium.">Free</button>'
            : '<button class="badge premium" data-act="tier-new" title="Ficha nova Premium. Clica para mudar para Free.">★ Premium</button>')
          : d.accessTier === 'free' ? `<span class="badge ok" title="Máximo de ${d.freeMaxQuestions} perguntas">Free</span>`
          : '<span class="badge premium">★ Premium</span>'}
      </div>

      <section>
        <div class="editor-meta">
          <div class="field"><label for="edTitle">Título da ficha</label>
            <input id="edTitle" data-m="title" maxlength="160" value="${esc(ed.title)}" placeholder="Ex.: Frações — partes iguais"></div>
          <div class="field"><label for="edSubject">Disciplina</label>
            <select id="edSubject" data-m="subject" ${hasPublished() ? 'disabled title="A disciplina de uma ficha publicada não pode mudar"' : ''}>${A.subjectOptions(ed.subjectId)}</select></div>
          <div class="field"><label for="edYear">Ano escolar</label><select id="edYear" data-m="year">${A.yearOptions(ed.year)}</select></div>
        </div>
        <label>Temas</label>
        <div id="edTopics" class="topic-pick"></div>
        <div id="edContents" class="content-pick"></div>
        <div class="version-info hint" style="margin:12px 0 0">${versionInfo(d, li)}</div>
      </section>

      <section>
        <div class="field"><label for="edInstructions">Instruções para a criança <span class="muted small">(opcional)</span></label>
          <textarea id="edInstructions" data-m="instructions" rows="2" placeholder="Ex.: Lê com atenção e responde ao teu ritmo.">${esc(ed.content.instructions || '')}</textarea></div>
        <details class="tool" data-ui="text" ${ed.ui.text ? 'open' : ''}>
          <summary>Texto de leitura <span class="muted small">(opcional — mostrado antes das perguntas)</span></summary>
          <textarea id="edText" data-m="text" rows="5" placeholder="Texto para a criança ler antes de responder.">${esc(ed.content.text || '')}</textarea>
        </details>
      </section>

      <section>
        <div class="row"><h2 style="margin:0">Perguntas</h2><span id="edQCount" class="badge grey"></span></div>
        <div id="qList"></div>
        <div class="add-q">
          <button class="secondary" data-act="add" data-type="multiple-choice">+ Escolha múltipla</button>
          <button class="secondary" data-act="add" data-type="true_false">+ Verdadeiro ou falso</button>
          <button class="secondary" data-act="add" data-type="written">+ Resposta aberta</button>
        </div>

        <details class="tool" data-ui="ai" ${ed.ui.ai ? 'open' : ''}>
          <summary>✨ Gerar perguntas com IA</summary>
          <p class="hint">Ajusta as quantidades, copia o pedido e cola-o na IA (ChatGPT, Claude, Gemini…). Depois cola aqui a resposta e escolhe substituir ou acrescentar às perguntas atuais.</p>
          <div class="grid">
            <div><label for="aiMc">Escolha múltipla</label><input id="aiMc" data-ai type="number" min="0" max="50" value="3"></div>
            <div><label for="aiTf">Verdadeiro ou falso</label><input id="aiTf" data-ai type="number" min="0" max="50" value="2"></div>
            <div><label for="aiWr">Resposta aberta</label><input id="aiWr" data-ai type="number" min="0" max="50" value="1"></div>
            <div><label for="aiExtra">Indicações extra</label><input id="aiExtra" data-ai placeholder="Ex.: contextos de compras no mercado"></div>
          </div>
          <label style="margin-top:12px" for="aiPrompt">Pedido para a IA</label>
          <textarea id="aiPrompt" class="ai-prompt" readonly></textarea>
          <div class="row mt"><button data-act="ai-copy">Copiar pedido</button><span id="aiInfo" class="hint" style="margin:0"></span></div>
          <label style="margin-top:14px" for="aiJson">Resposta da IA (JSON)</label>
          <textarea id="aiJson" class="code" style="min-height:160px" spellcheck="false" placeholder='{ "title": "…", "instructions": "…", "questions": [ … ] }'></textarea>
          <div class="row mt">
            <button data-act="ai-replace">Substituir perguntas</button>
            <button class="secondary" data-act="ai-append">Acrescentar às atuais</button>
          </div>
          <div id="aiMsg"></div>
          <details class="tool" style="background:#fff"><summary>Formato do JSON (referência)</summary><pre>${esc(A.schemaDoc)}</pre></details>
        </details>

        <details class="tool" data-ui="json" ${ed.ui.json ? 'open' : ''}>
          <summary>{ } Editar JSON do conteúdo</summary>
          <p class="hint">Para edições avançadas. Campos desconhecidos são preservados.</p>
          <textarea id="jsonEdit" class="code" spellcheck="false"></textarea>
          <div class="row mt"><button data-act="json-apply">Aplicar JSON</button><button class="secondary" data-act="json-refresh">Recarregar do editor</button></div>
          <div id="jsonMsg"></div>
        </details>

        <details class="tool" data-ui="preview" ${ed.ui.preview ? 'open' : ''}>
          <summary>👁 Pré-visualizar</summary>
          <div id="previewBox"></div>
        </details>
      </section>

      <div class="savebar"><div class="inner">
        <div class="status" id="edStatus"></div>
        <button class="secondary" data-act="back">Fechar</button>
        <button class="secondary" data-act="save-draft" id="edDraft">Guardar rascunho</button>
        <button class="success" data-act="save-publish" id="edPublish">Guardar e publicar</button>
        <button class="success" data-act="save-next" id="edNext" title="Publica esta ficha e começa outra com a mesma disciplina, ano, temas, conteúdos e tipo (sem perguntas)">Publicar e criar outra</button>
      </div></div>`;
    renderTopics();
    renderQuestions();
    refreshAiPrompt();
    if (ed.ui.json) $('jsonEdit').value = JSON.stringify(ed.content, null, 2);
    if (ed.ui.preview) $('previewBox').innerHTML = A.renderPreview(ed.content);
    window.scrollTo({ top: 0 });
    A.app.sync();
    if (ed.focusQuestionId) {
      const card = view.querySelector(`.q-card[data-qid="${CSS.escape(ed.focusQuestionId)}"]`);
      ed.focusQuestionId = null;
      if (card) { card.scrollIntoView({ block: 'center' }); card.classList.add('flash'); }
    }
  }

  function versionInfo(d, li) {
    if (!d) return 'Ficha nova: ao gravar é criada a versão 1. «Guardar rascunho» não a mostra aos responsáveis; «Guardar e publicar» sim.';
    const l = d.latest, pub = d.versions.find((v) => v.publishedAt);
    const parts = [];
    if (!l) return 'Sem versões.';
    if (l.publishedAt) {
      parts.push(`<span class="badge ok">v${l.versionNumber} publicada</span> em ${A.fmtDate(l.publishedAt)}.`);
      parts.push(`Alterar perguntas, ano ou temas cria a <b>v${l.versionNumber + 1}</b> (quem já tem a ficha atribuída mantém a v${l.versionNumber}). O título é atualizado em todas as versões.`);
    } else if (pub) {
      parts.push(`<span class="badge warn">v${l.versionNumber} em rascunho</span> Os responsáveis continuam a ver a v${pub.versionNumber}. Publica para a substituir.`);
    } else {
      parts.push(`<span class="badge warn">Rascunho</span> Nunca publicada: os responsáveis ainda não a veem.`);
    }
    if (d.status === 'archived') parts.push('<span class="badge grey">Arquivada</span> «Guardar e publicar» volta a mostrá-la aos responsáveis.');
    if (li && li.assignmentCount) parts.push(`${li.assignmentCount} atribuição(ões) a crianças.`);
    if (d.versions.length > 1) parts.push(`<span class="muted small">Histórico: ${d.versions.map((v) => `v${v.versionNumber}${v.publishedAt ? '' : ' (rascunho)'}`).join(', ')}</span>`);
    return parts.join(' ');
  }

  function renderTopics() {
    const topics = A.topicsFor(ed.subjectId, ed.year, ed.topicIds);
    $('edTopics').innerHTML = topics.map((t) => `
      <label class="${ed.topicIds.has(t.id) ? 'on' : ''}" ${t.archivedAt ? 'title="Tema arquivado: desmarca-o para gravar"' : ''}><input type="checkbox" data-topic="${t.id}" ${ed.topicIds.has(t.id) ? 'checked' : ''}> ${esc(t.name)}${t.archivedAt ? ' <span class="badge grey">arquivado</span>' : ''}</label>`).join('')
      + `<button class="sm secondary" data-act="new-topic">+ Novo tema</button>`
      + (topics.length ? '' : ' <span class="hint" style="margin:0">Ainda não há temas para esta disciplina e ano.</span>');
    renderContents();
  }

  // Conteúdos da grade da disciplina e ano (de qualquer tema; os temas escolhidos primeiro).
  // Só no admin: contam para a Cobertura e não criam versão nova.
  function renderContents() {
    const box = $('edContents');
    if (!box) return;
    if (A.state.contentsMissing) { box.innerHTML = ''; return; }
    const groups = A.state.topics.filter((t) => t.subjectId === ed.subjectId && t.schoolYear === Number(ed.year))
      .map((t) => ({ t, list: A.contentsFor(t.id) })).filter((g) => g.list.length)
      .sort((a, b) => (ed.topicIds.has(b.t.id) - ed.topicIds.has(a.t.id)) || a.t.name.localeCompare(b.t.name, 'pt'));
    // Conteúdos de outra disciplina/ano (depois de mudar estes campos) saem da ficha.
    const allowed = new Set(groups.flatMap((g) => g.list.map((c) => c.id)));
    [...ed.contentIds].forEach((id) => { if (!allowed.has(id)) ed.contentIds.delete(id); });
    const chip = (c) => `<label class="${ed.contentIds.has(c.id) ? 'on' : ''}"><input type="checkbox" data-content="${c.id}" ${ed.contentIds.has(c.id) ? 'checked' : ''}> ${esc(c.name)}${c.semester ? ` <span class="muted small">${c.semester}.º S</span>` : ''}</label>`;
    const n = ed.contentIds.size;
    box.innerHTML = !groups.length
      ? '<label>Conteúdos da grade</label><span class="hint">Ainda não há conteúdos para esta disciplina e ano (adiciona-os em Cobertura).</span>'
      : `<details class="tool" ${n || ed.topicIds.size ? 'open' : ''}><summary>Conteúdos da grade <span class="badge ${n ? 'ok' : 'warn'}">${n} marcado${n === 1 ? '' : 's'}</span>
          <span class="muted small">(só admin — contam para a Cobertura; mudar não cria versão nova)</span></summary>
        ${groups.map((g) => `<div class="grp"><b>${esc(g.t.name)}${ed.topicIds.has(g.t.id) ? ' ✓' : ''}</b><div class="topic-pick">${g.list.map(chip).join('')}</div></div>`).join('')}
      </details>`;
  }

  function renderQuestions() {
    const qs = ed.content.questions;
    $('qList').innerHTML = qs.length ? qs.map((q, i) => qCard(q, i, qs.length, qs[i - 1])).join('')
      : '<div class="empty">Sem perguntas. Adiciona abaixo ou gera-as com a IA.</div>';
    validate();
  }

  function qCard(q, i, total, prev) {
    const typeOpts = Object.entries(A.typeLabel).map(([v, l]) => `<option value="${v}" ${q.type === v ? 'selected' : ''}>${l}</option>`).join('');
    let body = `<textarea data-f="prompt" rows="2" placeholder="${q.type === 'true_false' ? 'Afirmação (a criança decide se é verdadeira ou falsa)' : 'Enunciado da pergunta'}">${esc(q.prompt || '')}</textarea>`;
    body += imageBlock(q, prev);
    if (q.type === 'multiple-choice') {
      const opts = Array.isArray(q.options) ? q.options : [];
      body += `<div class="opts">` + opts.map((o, j) => `
        <div class="opt ${o.id === q.correctAnswer ? 'correct' : ''}">
          <input type="radio" name="c-${i}" data-f="correct" value="${esc(o.id)}" ${o.id === q.correctAnswer ? 'checked' : ''} title="Marcar como resposta certa">
          <span class="letter">${letter(j)}</span>
          <input type="text" data-f="opt-text" data-o="${j}" value="${esc(o.text || '')}" placeholder="Opção ${letter(j)}">
          <button class="icon" data-act="opt-del" data-o="${j}" ${opts.length <= 2 ? 'disabled' : ''} title="Remover opção">✕</button>
        </div>`).join('') + `</div>
        <div class="row"><button class="sm secondary" data-act="opt-add" ${opts.length >= 8 ? 'disabled' : ''}>+ Opção</button>
        <span class="hint" style="margin:0">Marca o círculo da opção certa.</span></div>`;
    } else if (q.type === 'true_false') {
      body += `<div class="tf">
        <label class="${q.correctAnswer === true ? 'on' : ''}"><input type="radio" name="tf-${i}" data-f="tf" value="true" ${q.correctAnswer === true ? 'checked' : ''}> Verdadeiro</label>
        <label class="${q.correctAnswer === false ? 'on' : ''}"><input type="radio" name="tf-${i}" data-f="tf" value="false" ${q.correctAnswer === false ? 'checked' : ''}> Falso</label>
      </div>`;
    } else {
      body += `<p class="hint" style="margin:8px 0">A criança responde por escrito ou no caderno; é corrigida pelos responsáveis.</p>`;
    }
    const expLabel = q.type === 'written' ? 'Resposta esperada e critérios para os responsáveis (não é mostrada à criança)' : 'Explicação mostrada à criança na correção';
    body += `<label class="small" style="margin-top:10px">${expLabel}</label>
      <textarea data-f="explanation" rows="2">${esc(q.explanation || '')}</textarea><div class="q-err"></div>`;
    return `<div class="q-card" data-q="${i}" data-qid="${esc(q.id)}">
      <div class="q-head"><span class="num">${i + 1}</span><select data-f="type">${typeOpts}</select>
        <code title="Identificador interno da pergunta">${esc(q.id)}</code><span class="spacer"></span>
        <button class="icon" data-act="q-up" ${i === 0 ? 'disabled' : ''} title="Subir">↑</button>
        <button class="icon" data-act="q-down" ${i === total - 1 ? 'disabled' : ''} title="Descer">↓</button>
        <button class="icon" data-act="q-dup" title="Duplicar">⧉</button>
        <button class="icon" data-act="q-del" title="Apagar pergunta">🗑</button>
      </div>${body}</div>`;
  }

  // Imagem opcional (mostrada à criança acima do enunciado).
  // Pedido de imagem (fichas geradas com IA): descrição para gerar/procurar a imagem, com botão para copiar.
  function imageRequestBlock(q) {
    const r = q.imageRequest;
    if (!r || typeof r !== 'object' || !r.description) return '';
    return `<div class="img-req"><b>📝 Imagem a criar</b>${A.isPlaceholderImage(q.image) ? ' <span class="badge warn">Imagem provisória: troca antes de publicar</span>' : ''}
      <div class="small">${esc(r.description)}</div>
      <div class="row"><button class="sm" data-act="img-ai">✨ ${A.isPlaceholderImage(q.image) || !q.image ? 'Gerar imagem com IA' : 'Gerar outra com IA'}</button>
        <button class="sm secondary" data-act="img-copy">Copiar descrição (com o estilo)</button>
        <span class="hint" style="margin:0">A imagem gerada substitui a atual (grava a ficha para a guardar). Enviar uma imagem tua tira este pedido.</span></div></div>`;
  }

  // Botão para replicar a imagem (e o texto alternativo) da pergunta anterior.
  function prevImageButton(q, prev) {
    if (!prev || !prev.image || !prev.image.path) return '';
    if (q.image && q.image.path === prev.image.path) return '';
    return `<button class="sm secondary" data-act="img-prev" title="Usa a mesma imagem e o mesmo texto alternativo da pergunta anterior">⤵ Usar imagem da pergunta anterior</button>`;
  }

  function imageBlock(q, prev) {
    if (q.image && q.image.path) {
      return imageRequestBlock(q) + `<div class="q-img">
        <img src="${esc(A.imageUrl(q.image.path))}" alt="${esc(q.image.alt || '')}" loading="lazy">
        <div class="q-img-side">
          <label class="small">Descrição da imagem <span class="muted">(para leitores de ecrã)</span></label>
          <input type="text" data-f="image-alt" maxlength="300" value="${esc(q.image.alt || '')}" placeholder="Ex.: Três maçãs vermelhas numa mesa">
          <div class="row"><label class="sm secondary btn-file">Trocar imagem<input type="file" data-f="image-file" accept="image/png,image/jpeg,image/webp,image/gif" hidden></label>
          <button class="sm secondary" data-act="img-del">Remover imagem</button>${prevImageButton(q, prev)}</div>
        </div></div>`;
    }
    return imageRequestBlock(q) + `<div class="row q-img-add"><label class="sm secondary btn-file">🖼 Adicionar imagem<input type="file" data-f="image-file" accept="image/png,image/jpeg,image/webp,image/gif" hidden></label>${prevImageButton(q, prev)}
      <span class="hint" style="margin:0">Opcional · PNG, JPEG, WebP ou GIF · fotos grandes são reduzidas</span></div>`;
  }

  // Gera a imagem da pergunta com o Gemini (descrição + estilo base) e substitui a atual. O pedido fica, para gerar outra.
  async function generateQuestionImage(i, btn) {
    const q = ed.content.questions[i];
    if (!q || !q.imageRequest) return;
    if (!A.gemini.ready()) { A.toast('warn', 'Configura primeiro o token do Gemini em Configurações › ✨ Gemini.'); return; }
    if (!ed.title.trim()) { A.toast('warn', 'Indica primeiro o título da ficha: faz parte do nome da imagem.'); return; }
    const label = btn.textContent;
    btn.disabled = true; btn.textContent = 'A gerar… (pode levar 1 min)';
    try {
      const blob = await A.gemini.generateImage(A.imageStylePrompt(q.imageRequest.description, ed.year), {
        onRetry: (s, n, max) => { btn.textContent = `Modelo sobrecarregado; tentativa ${n}/${max} em ${s} s…`; },
        onWait: (s) => { btn.textContent = `À espera do limite por minuto (${s} s)…`; },
      });
      const base = A.questionImageBase({ subject: A.subject(ed.subjectId)?.name || '', year: ed.year, title: ed.title, questionId: q.id });
      const path = await A.uploadImage(blob, base);
      const alt = (q.image && !A.isPlaceholderImage(q.image) && q.image.alt) || q.imageRequest.alt || (q.image && q.image.alt) || '';
      q.image = { path, ...(alt ? { alt } : {}) };
      changed({ questions: true });
      A.toast('ok', 'Imagem gerada ✓ Confere-a e grava a ficha para a guardar.');
    } catch (e) {
      A.fail(e);
      btn.disabled = false; btn.textContent = label;
    }
  }

  async function uploadQuestionImage(input) {
    const file = input.files && input.files[0];
    const card = input.closest('.q-card');
    if (!file || !card) return;
    const q = ed.content.questions[Number(card.dataset.q)];
    // O nome do ficheiro identifica a ficha (disciplina/ano/título) e a pergunta.
    if (!ed.title.trim()) { A.toast('warn', 'Indica primeiro o título da ficha: faz parte do nome da imagem.'); input.value = ''; return; }
    if (!q.id || !q.id.trim()) { A.toast('warn', 'A pergunta precisa de identificador.'); input.value = ''; return; }
    const label = input.closest('label');
    if (label) label.classList.add('busy');
    try {
      const base = A.questionImageBase({ subject: A.subject(ed.subjectId)?.name || '', year: ed.year, title: ed.title, questionId: q.id });
      const path = await A.uploadImage(file, base);
      const alt = (q.image && q.image.alt) || (q.imageRequest && q.imageRequest.alt) || '';
      q.image = { path, ...(alt ? { alt } : {}) };
      delete q.imageRequest; // a imagem verdadeira já existe
      changed({ questions: true });
      A.toast('ok', 'Imagem enviada ✓ Grava a ficha para a guardar.');
    } catch (e) {
      A.fail(e);
      if (label) label.classList.remove('busy');
    }
    input.value = '';
  }

  // ---------- Validação ----------
  function metaErrors() {
    const e = [];
    if (!ed.title.trim()) e.push('Indica o título.');
    if (ed.title.trim().length > 160) e.push('O título tem mais de 160 caracteres.');
    if (!ed.subjectId) e.push('Escolhe a disciplina.');
    if (!ed.topicIds.size) e.push('Escolhe pelo menos um tema.');
    return e;
  }

  function validate() {
    const { errors } = A.checkContent(ed.content);
    const byQ = new Map();
    errors.filter((e) => e.q != null).forEach((e) => byQ.set(e.q, [...(byQ.get(e.q) || []), e.text]));
    document.querySelectorAll('#qList .q-card').forEach((card) => {
      const list = byQ.get(Number(card.dataset.q)) || [];
      card.classList.toggle('has-err', list.length > 0);
      card.querySelector('.q-err').textContent = list.join(' ');
    });
    const general = [...metaErrors(), ...errors.filter((e) => e.q == null).map((e) => e.text)];
    const qErrCount = byQ.size;
    const counts = A.countByType(ed.content.questions);
    $('edQCount').textContent = `${ed.content.questions.length} • ` +
      (Object.entries(counts).map(([t, c]) => `${c} ${A.typeShort[t] || t}`).join(' • ') || 'nenhuma');
    const ok = general.length === 0 && qErrCount === 0;
    let status = ok ? '<span class="badge ok">Pronta a gravar</span>'
      : `<span class="badge err">${general.length + qErrCount} problema(s)</span> <span class="small">${esc(general.concat(qErrCount ? [`${qErrCount} pergunta(s) por completar.`] : []).join(' '))}</span>`;
    if (ed.dirty) status += ' <span class="badge warn">Alterações por gravar</span>';
    if (ed.data && ed.data.accessTier === 'free' && ed.content.questions.length > ed.data.freeMaxQuestions) {
      status += ` <span class="badge err">Ficha Free: máximo de ${ed.data.freeMaxQuestions} perguntas — não vai ser possível publicar</span>`;
    }
    if (ed.data && latestPublished() && contentChanged()) status += ` <span class="badge">Vai criar a v${ed.data.latest.versionNumber + 1}</span>`;
    $('edStatus').innerHTML = status;
    $('edDraft').disabled = !ok;
    $('edPublish').disabled = !ok;
    $('edNext').disabled = !ok;
    $('edDraft').title = latestPublished() ? 'Grava sem mudar o que os responsáveis veem (uma nova versão fica em rascunho)' : 'Grava sem mostrar aos responsáveis';
    return ok;
  }

  function changed({ questions = false, preview = true } = {}) {
    ed.dirty = true;
    if (questions) renderQuestions(); else validate();
    if (preview && ed.ui.preview) $('previewBox').innerHTML = A.renderPreview(ed.content);
  }

  // ---------- Perguntas ----------
  function newQuestionId(taken = new Set(ed.content.questions.map((q) => q.id))) {
    let n = ed.content.questions.length + 1;
    while (taken.has('q' + n)) n++;
    return 'q' + n;
  }
  function newOptionId(q) {
    const used = new Set(q.options.map((o) => o.id));
    for (let c = 97; c < 123; c++) if (!used.has(String.fromCharCode(c))) return String.fromCharCode(c);
    return 'o' + Date.now();
  }
  function blankQuestion(type) {
    const q = { id: newQuestionId(), type, prompt: '' };
    if (type === 'multiple-choice') { q.options = [{ id: 'a', text: '' }, { id: 'b', text: '' }, { id: 'c', text: '' }]; q.correctAnswer = null; }
    if (type === 'true_false') q.correctAnswer = null;
    return q;
  }
  function changeType(q, type) {
    if (q.type === type) return;
    q.type = type;
    delete q.options; delete q.correctAnswer;
    if (type === 'multiple-choice') { q.options = [{ id: 'a', text: '' }, { id: 'b', text: '' }, { id: 'c', text: '' }]; q.correctAnswer = null; }
    if (type === 'true_false') q.correctAnswer = null;
  }

  // ---------- IA ----------
  const int = (v) => Math.max(0, Math.min(50, parseInt(v, 10) || 0));
  function refreshAiPrompt() {
    if (!$('aiPrompt')) return;
    const counts = { mc: int($('aiMc').value), tf: int($('aiTf').value), wr: int($('aiWr').value) };
    const total = counts.mc + counts.tf + counts.wr;
    $('aiInfo').textContent = total < 1 || total > 50 ? 'O total de perguntas tem de estar entre 1 e 50.' : `${total} perguntas no total.`;
    $('aiPrompt').value = A.buildAiPrompt({
      year: ed.year, subject: A.subject(ed.subjectId)?.name || '', counts, extra: $('aiExtra').value.trim(), title: ed.title.trim(),
      topics: [...ed.topicIds].map((id) => A.topic(id)?.name).filter(Boolean),
      contents: [...ed.contentIds].map((id) => A.state.contents.find((c) => c.id === id)?.name).filter(Boolean),
    });
  }

  function applyAi(mode) {
    const r = A.normalizeImport($('aiJson').value);
    if (r.errors.length) {
      $('aiMsg').innerHTML = A.msg('err', `<b>${r.errors.length} erro(s) no JSON:</b><ul>${r.errors.map((e) => `<li>${esc(e)}</li>`).join('')}</ul>`);
      return;
    }
    const current = ed.content.questions;
    if (mode === 'replace') {
      if (current.length && !confirm(`Substituir as ${current.length} perguntas atuais pelas ${r.content.questions.length} da IA?`)) return;
      ed.content.questions = r.content.questions;
    } else {
      const taken = new Set(current.map((q) => q.id));
      const added = r.content.questions.map((q) => {
        const copy = { ...q };
        if (taken.has(copy.id)) copy.id = newQuestionId(taken);
        taken.add(copy.id);
        return copy;
      });
      ed.content.questions = current.concat(added);
    }
    for (const key of ['instructions', 'text']) {
      if (r.content[key] && (mode === 'replace' || !ed.content[key])) ed.content[key] = r.content[key];
    }
    if (r.title && !ed.title.trim()) ed.title = r.title;
    if (ed.content.text) ed.ui.text = true;
    ed.dirty = true;
    render();
    $('aiMsg').innerHTML = A.msg('ok', `${r.content.questions.length} pergunta(s) ${mode === 'replace' ? 'carregadas' : 'acrescentadas'}. Revê-as acima antes de gravar.`)
      + (r.warnings.length ? A.msg('warn', `<b>Avisos:</b><ul>${r.warnings.map((e) => `<li>${esc(e)}</li>`).join('')}</ul>`) : '');
  }

  function applyJson() {
    let data;
    try { data = JSON.parse($('jsonEdit').value); }
    catch (e) { $('jsonMsg').innerHTML = A.msg('err', 'JSON inválido: ' + esc(e.message)); return; }
    if (Array.isArray(data)) data = { ...ed.content, questions: data };
    if (!data || typeof data !== 'object' || !Array.isArray(data.questions)) {
      $('jsonMsg').innerHTML = A.msg('err', 'O conteúdo tem de ser um objeto com a lista "questions".');
      return;
    }
    ed.content = data;
    ed.dirty = true;
    render();
    $('jsonMsg').innerHTML = A.msg('ok', 'JSON aplicado. Os problemas aparecem em cada pergunta.');
  }

  // ---------- Gravar ----------
  // Dados que passam para a ficha seguinte («Publicar e criar outra»).
  function nextFrom() {
    const m = ed.title.trim().match(/^(.*\S)\s+-\s+\d+$/);
    return {
      base: m ? m[1] : null, title: ed.title.trim(),
      prefill: { subjectId: ed.subjectId, year: Number(ed.year), topicIds: [...ed.topicIds], contentIds: [...ed.contentIds],
        tier: (ed.data ? ed.data.accessTier : ed.tier) === 'free' ? 'free' : 'premium' },
      carry: { instructions: ed.content.instructions || '', text: ed.content.text || '' },
      returnTo: ed.returnTo,
    };
  }

  async function save(publish, next = false) {
    if (!validate()) return;
    const pending = ed.content.questions.filter((q) => A.isPlaceholderImage(q.image)).map((q) => q.id);
    if (publish && pending.length) {
      A.toast('warn', `Há ${pending.length} imagem(ns) provisória(s) (${pending.map(esc).join(', ')}). Troca-as antes de publicar ou grava como rascunho.`, 7000);
      return;
    }
    const content = A.cleanContent(ed.content);
    const d = ed.data;
    const newVersion = d && latestPublished() && contentChanged();
    if (publish && newVersion && ed.listItem && ed.listItem.assignmentCount) {
      if (!confirm(`Publicar a v${d.latest.versionNumber + 1}?\n\nAs ${ed.listItem.assignmentCount} atribuição(ões) existentes continuam com a versão que já tinham; as novas atribuições usam a nova versão.`)) return;
    }
    const nx = next ? nextFrom() : null;
    $('edDraft').disabled = $('edPublish').disabled = $('edNext').disabled = true;
    try {
      const r = await A.rpc('admin_save_worksheet', {
        p_worksheet_id: ed.id || null, p_subject_id: ed.subjectId, p_school_year: Number(ed.year),
        p_topic_ids: [...ed.topicIds], p_title: ed.title.trim(), p_content: content, p_publish: !!publish,
      });
      // A ficha já está gravada: se os conteúdos falharem, voltar a gravar não cria outra ficha.
      const isNew = !ed.id;
      if (isNew) ed.id = r.worksheetId;
      if (isNew && ed.tier === 'free') {
        await A.rpc('admin_set_worksheet_tier', { p_id: r.worksheetId, p_tier: 'free' });
        ed.tier = 'saved';
      }
      const contentIds = [...ed.contentIds].sort();
      if (!A.state.contentsMissing && contentIds.join(',') !== ed.originalContents) {
        await A.rpc('admin_set_worksheet_contents', { p_worksheet_id: r.worksheetId, p_content_ids: contentIds });
      }
      const text = r.newVersion && r.published ? `Versão ${r.versionNumber} criada e publicada ✓`
        : r.newVersion ? `Versão ${r.versionNumber} gravada como rascunho (os responsáveis não a veem ainda).`
        : r.publishedNow ? `Versão ${r.versionNumber} publicada ✓`
        : r.published ? 'Alterações gravadas ✓' : 'Rascunho gravado ✓';
      // Depois de gravar, volta à lista de fichas (ou à Cobertura, se veio de lá), já atualizada.
      const back = ed.returnTo;
      ed = null;
      A.worksheets.closeEditor();
      await A.app.reload();
      if (nx) {
        // Título seguinte: «‹conteúdo› - 02», «- 03», … (ou o mesmo título, se não tiver número).
        const pre = { ...nx.prefill, title: nx.base ? A.coverage.nextTitle(nx.base, nx.prefill.subjectId, nx.prefill.year) : nx.title };
        const q = new URLSearchParams({ disciplina: pre.subjectId, ano: pre.year, titulo: pre.title, tipo: pre.tier });
        pre.topicIds.forEach((t) => q.append('tema', t));
        pre.contentIds.forEach((c) => q.append('conteudo', c));
        const slug = { coverage: 'cobertura', worksheets: 'fichas' }[nx.returnTo];
        if (slug) q.set('voltar', slug);
        await E.open(null, { force: true, prefill: pre, query: q.toString(), returnTo: nx.returnTo, carry: nx.carry });
        A.toast('ok', `${text} Nova ficha pronta.`);
        return;
      }
      if (back) A.app.showTab(back);
      A.toast('ok', text);
    } catch (e) {
      A.fail(e);
      validate();
    }
  }

  // ---------- Eventos ----------
  E.init = () => {
    const view = $('wsEditorView');

    view.addEventListener('input', (ev) => {
      const el = ev.target;
      if (!ed) return;
      if (el.dataset.ai !== undefined) { refreshAiPrompt(); return; }
      const m = el.dataset.m;
      if (m === 'title') { ed.title = el.value; changed({ preview: false }); return; }
      if (m === 'instructions' || m === 'text') { ed.content[m] = el.value; changed(); return; }
      const card = el.closest('.q-card');
      if (!card) return;
      const q = ed.content.questions[Number(card.dataset.q)];
      const f = el.dataset.f;
      if (f === 'prompt' || f === 'explanation') { q[f] = el.value; changed(); }
      else if (f === 'opt-text') { q.options[Number(el.dataset.o)].text = el.value; changed(); }
      else if (f === 'image-alt' && q.image) { q.image.alt = el.value; changed(); }
    });

    view.addEventListener('change', (ev) => {
      const el = ev.target;
      if (!ed) return;
      const m = el.dataset.m;
      if (m === 'subject' || m === 'year') {
        if (m === 'subject') ed.subjectId = el.value; else ed.year = Number(el.value);
        const valid = new Set(A.topicsFor(ed.subjectId, ed.year).map((t) => t.id));
        const removed = [...ed.topicIds].filter((id) => !valid.has(id));
        removed.forEach((id) => ed.topicIds.delete(id));
        if (removed.length) A.toast('warn', `${removed.length} tema(s) desmarcado(s): não pertencem à disciplina/ano escolhidos.`);
        renderTopics(); refreshAiPrompt(); changed({ preview: false });
        return;
      }
      if (el.dataset.topic) {
        if (el.checked) ed.topicIds.add(el.dataset.topic); else ed.topicIds.delete(el.dataset.topic);
        el.closest('label').classList.toggle('on', el.checked);
        renderContents(); refreshAiPrompt(); changed({ preview: false });
        return;
      }
      if (el.dataset.content) {
        if (el.checked) ed.contentIds.add(el.dataset.content); else ed.contentIds.delete(el.dataset.content);
        el.closest('label').classList.toggle('on', el.checked);
        changed({ preview: false });
        return;
      }
      const card = el.closest('.q-card');
      if (!card) return;
      const q = ed.content.questions[Number(card.dataset.q)];
      const f = el.dataset.f;
      if (f === 'image-file') { uploadQuestionImage(el); return; }
      if (f === 'type') { changeType(q, el.value); changed({ questions: true }); }
      else if (f === 'correct') {
        q.correctAnswer = el.value;
        card.querySelectorAll('.opt').forEach((row) => row.classList.toggle('correct', row.querySelector('[data-f=correct]').checked));
        changed();
      } else if (f === 'tf') {
        q.correctAnswer = el.value === 'true';
        card.querySelectorAll('.tf label').forEach((l) => l.classList.toggle('on', l.querySelector('input').checked));
        changed();
      }
    });

    // Guarda o estado aberto/fechado dos painéis entre renders.
    view.addEventListener('toggle', (ev) => {
      const key = ev.target.dataset && ev.target.dataset.ui;
      if (!ed || !key) return;
      ed.ui[key] = ev.target.open;
      if (key === 'json' && ev.target.open) $('jsonEdit').value = JSON.stringify(ed.content, null, 2);
      if (key === 'preview' && ev.target.open) $('previewBox').innerHTML = A.renderPreview(ed.content);
      if (key === 'ai' && ev.target.open) refreshAiPrompt();
    }, true);

    view.addEventListener('click', async (ev) => {
      const btn = ev.target.closest('button[data-act]');
      if (!btn || !ed) return;
      ev.preventDefault();
      const act = btn.dataset.act;
      const card = btn.closest('.q-card');
      const i = card ? Number(card.dataset.q) : -1;
      const qs = ed.content.questions;
      switch (act) {
        case 'back': close(); return;
        case 'tier-new': ed.tier = ed.tier === 'free' ? 'premium' : 'free'; render(); return;
        case 'save-draft': save(false); return;
        case 'save-publish': save(true); return;
        case 'save-next': save(true, true); return;
        case 'add': {
          qs.push(blankQuestion(btn.dataset.type));
          changed({ questions: true });
          const cards = document.querySelectorAll('#qList .q-card');
          const last = cards[cards.length - 1];
          last.scrollIntoView({ block: 'center', behavior: 'smooth' });
          last.querySelector('[data-f=prompt]').focus({ preventScroll: true });
          return;
        }
        case 'q-up': [qs[i - 1], qs[i]] = [qs[i], qs[i - 1]]; changed({ questions: true }); return;
        case 'q-down': [qs[i + 1], qs[i]] = [qs[i], qs[i + 1]]; changed({ questions: true }); return;
        case 'q-dup': { const copy = clone(qs[i]); copy.id = newQuestionId(); qs.splice(i + 1, 0, copy); changed({ questions: true }); return; }
        case 'q-del':
          if ((qs[i].prompt || '').trim() && !confirm(`Apagar a pergunta ${i + 1}?`)) return;
          qs.splice(i, 1); changed({ questions: true }); return;
        // Só tira a imagem da pergunta; o ficheiro fica no bucket (versões antigas podem usá-lo).
        case 'img-del': delete qs[i].image; changed({ questions: true }); return;
        case 'img-prev': {
          const src = i > 0 && qs[i - 1].image;
          if (!src || !src.path) return;
          if (qs[i].image && qs[i].image.path && !A.isPlaceholderImage(qs[i].image)
            && !confirm(`Substituir a imagem da pergunta ${i + 1} pela da pergunta anterior?`)) return;
          qs[i].image = { ...src };
          if (!A.isPlaceholderImage(src)) delete qs[i].imageRequest; // já tem imagem verdadeira
          changed({ questions: true }); return;
        }
        case 'img-copy': A.copy(A.imageStylePrompt(qs[i].imageRequest.description, ed.year), btn, 'Copiado ✓'); return;
        case 'img-ai': generateQuestionImage(i, btn); return;
        case 'opt-add': { const q = qs[i]; q.options.push({ id: newOptionId(q), text: '' }); changed({ questions: true });
          const inputs = document.querySelectorAll(`.q-card[data-q="${i}"] [data-f=opt-text]`); inputs[inputs.length - 1].focus(); return; }
        case 'opt-del': { const q = qs[i]; const [removed] = q.options.splice(Number(btn.dataset.o), 1);
          if (removed && removed.id === q.correctAnswer) q.correctAnswer = null; changed({ questions: true }); return; }
        case 'new-topic': {
          if (!ed.subjectId) { A.toast('warn', 'Escolhe primeiro a disciplina.'); return; }
          const t = await A.topics.editTopic(null, { subjectId: ed.subjectId, year: ed.year, fixed: true });
          if (t) { ed.topicIds.add(t.id); renderTopics(); refreshAiPrompt(); changed({ preview: false }); }
          return;
        }
        case 'ai-copy': A.copy($('aiPrompt').value, btn); return;
        case 'ai-replace': applyAi('replace'); return;
        case 'ai-append': applyAi('append'); return;
        case 'json-apply': applyJson(); return;
        case 'json-refresh': $('jsonEdit').value = JSON.stringify(ed.content, null, 2); $('jsonMsg').innerHTML = ''; return;
      }
    });
  };
})();
