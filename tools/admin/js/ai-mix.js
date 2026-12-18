// Fichas por IA dos responsáveis (Premium): quanto de cada tipo de pergunta sai, por ano e disciplina.
// Cada tipo tem um intervalo em %: ao criar a ficha o servidor sorteia um valor dentro de cada intervalo,
// normaliza para 100 % e converte em número de perguntas. Requer a migration 202612170001.
(() => {
  'use strict';
  const A = window.A, $ = A.$, esc = A.esc;
  const M = A.aiMix = {};
  let rules = [], loadError = null, model = '', fallback = '', keyStatus = { configured: false };

  const TYPES = [
    { key: 'mc', label: 'Escolha múltipla', short: 'EM' },
    { key: 'tf', label: 'Verdadeiro/falso', short: 'V/F' },
    { key: 'short', label: 'Completar (resposta curta)', short: 'Completar' },
    { key: 'open', label: 'Resposta aberta', short: 'Aberta' },
  ];

  M.load = async () => {
    try { let m; [rules, m, keyStatus] = await Promise.all([A.rpc('admin_list_ai_mix_rules'), A.rpc('admin_get_ai_models'), A.rpc('admin_ai_api_key_status')]); rules = rules || []; model = m?.model || ''; fallback = m?.fallback || ''; loadError = null; }
    catch (e) { rules = []; loadError = `${e.message} — aplica as migrations 202612170001, 202612180002, 202612180003 e 202612180004.`; }
  };

  // Média esperada para n perguntas (pontos médios dos intervalos, normalizados).
  function example(r, n = 12) {
    const mid = TYPES.map((t) => (r[t.key][0] + r[t.key][1]) / 2), sum = mid.reduce((a, b) => a + b, 0) || 1;
    return TYPES.map((t, i) => ({ t, n: Math.round((mid[i] / sum) * n * 10) / 10 })).filter((x) => x.n > 0)
      .map((x) => `${x.n} ${x.t.short}`).join(' • ');
  }
  const range = (r) => (r[0] === r[1] ? `${r[0]} %` : `${r[0]}–${r[1]} %`);

  function problem(r) {
    const mins = TYPES.reduce((n, t) => n + r[t.key][0], 0), maxs = TYPES.reduce((n, t) => n + r[t.key][1], 0);
    if (TYPES.some((t) => !(r[t.key][0] >= 0 && r[t.key][1] <= 100 && r[t.key][0] <= r[t.key][1]))) return 'Em cada tipo, o mínimo tem de ser ≤ máximo, entre 0 e 100.';
    if (mins > 100) return `A soma dos mínimos é ${mins} %: não pode passar de 100 %.`;
    if (maxs < 100) return `A soma dos máximos é ${maxs} %: tem de chegar a 100 %.`;
    return '';
  }

  M.render = () => {
    const box = $('aiMixBox');
    if (!box) return;
    if (loadError) { box.innerHTML = A.msg('err', esc(loadError)); return; }
    const byYear = (y) => rules.filter((r) => r.schoolYear === y);
    const row = (r, y) => `<tr>
      <td>${r.subjectId ? '' : `<b>${y}.º ano</b>`}</td>
      <td>${r.subjectId ? '↳ ' + esc(r.subjectName || '') : '<span class="muted">Todas as disciplinas</span>'}</td>
      ${TYPES.map((t) => `<td>${range(r[t.key])}</td>`).join('')}
      <td class="small muted">${esc(example(r))}</td>
      <td class="actions"><button class="sm secondary" data-mix="edit" data-year="${y}" data-subject="${r.subjectId || ''}">Editar</button>
        ${r.subjectId ? `<button class="sm danger" data-mix="del" data-id="${r.id}">Apagar</button>` : ''}</td></tr>`;
    box.innerHTML = `<section>
      <h3>Modelo e chave da API</h3>
      <div class="field"><label for="aiModel">Modelo Gemini</label>
        <div class="row"><input id="aiModel" value="${esc(model)}" maxlength="80" placeholder="gemini-3.5-flash-lite" style="max-width:320px"></div>
        <label for="aiFallback" class="mt">Modelo de reserva (opcional)</label>
        <div class="row"><input id="aiFallback" value="${esc(fallback)}" maxlength="80" placeholder="gemini-3.1-flash-lite" style="max-width:320px">
          <button id="aiModelSave" class="sm">Guardar modelos</button></div>
        <p class="hint">Usados ao criar as fichas dos responsáveis. Se o principal estiver sobrecarregado ou sem quota, passa-se ao de reserva (cada modelo tem a sua quota).
          </p></div>
      <div class="field"><label for="aiKey">Chave da API Gemini</label>
        <div class="row"><input id="aiKey" type="password" autocomplete="off" maxlength="200" placeholder="${keyStatus?.configured ? 'Colar uma chave nova para substituir' : 'Colar a chave (AIza…)'}" style="max-width:320px">
          <button id="aiKeySave" class="sm">Guardar chave</button>
          ${keyStatus?.configured ? '<button id="aiKeyDel" class="sm danger">Remover</button>' : ''}</div>
        <p class="hint">${keyStatus?.configured
          ? `Chave configurada aqui (termina em <b>${esc(keyStatus.last4 || '')}</b>). Nunca é mostrada de novo.`
          : 'Nenhuma chave guardada aqui: usa-se o segredo <code>GEMINI_API_KEY</code> do servidor, se existir.'}
          A chave fica guardada na base de dados deste projeto e só o servidor a lê.</p></div>
      <h3>Mistura de perguntas por ano e disciplina</h3>
      <p class="hint">Quando um responsável cria uma ficha com IA, o app sorteia quantas perguntas saem de cada tipo dentro destes intervalos.
        Há uma regra geral por ano e, se precisares, uma regra própria por disciplina. O máximo de perguntas, as fichas por dia (Premium) e a ficha de experiência (Free) estão em <b>Planos e limites</b>.</p>
      <div style="overflow-x:auto"><table class="tbl">
      <thead><tr><th>Ano</th><th>Disciplina</th>${TYPES.map((t) => `<th>${esc(t.short)}</th>`).join('')}<th>Exemplo (12 perguntas)</th><th></th></tr></thead>
      <tbody>${[1, 2, 3, 4, 5, 6, 7, 8, 9].map((y) => byYear(y).map((r) => row(r, y)).join('')).join('')}</tbody></table></div>
      <div class="row mt"><button id="aiMixAdd" class="sm secondary">+ Regra para uma disciplina</button></div></section>`;
  };

  async function edit(year, subjectId) {
    const cur = rules.find((r) => r.schoolYear === year && (r.subjectId || '') === (subjectId || ''))
      || rules.find((r) => r.schoolYear === year && !r.subjectId);
    if (!cur) return;
    const subjectName = subjectId ? A.subject(subjectId)?.name || '' : '';
    const num = (t, i) => `<input name="${t.key}${i}" type="number" min="0" max="100" step="1" value="${cur[t.key][i]}" required style="width:80px">`;
    const ok = await A.dialog({
      title: `${year}.º ano • ${subjectId ? esc(subjectName) : 'todas as disciplinas'}`,
      body: `<p class="hint">Percentagem de perguntas de cada tipo. Ao criar uma ficha sorteia-se um valor entre o mínimo e o máximo de cada tipo e ajusta-se tudo para 100 %.
          Usa 0–0 para um tipo nunca sair. A soma dos mínimos não pode passar de 100 % e a dos máximos tem de chegar a 100 %.</p>
        <table class="tbl"><thead><tr><th>Tipo</th><th>Mínimo %</th><th>Máximo %</th></tr></thead><tbody>
          ${TYPES.map((t) => `<tr><td>${esc(t.label)}</td><td>${num(t, 0)}</td><td>${num(t, 1)}</td></tr>`).join('')}</tbody></table>`,
      onSubmit: async (form) => {
        const ranges = {};
        TYPES.forEach((t) => { ranges[t.key] = [Number(form[t.key + 0].value), Number(form[t.key + 1].value)]; });
        const p = problem(ranges);
        if (p) throw new Error(p);
        return A.rpc('admin_save_ai_mix_rule', { p_school_year: year, p_subject_id: subjectId || null, p_ranges: ranges });
      },
    });
    if (!ok) return;
    A.toast('ok', 'Regra guardada.');
    await M.load(); M.render();
  }

  async function add() {
    const year = await A.dialog({
      title: 'Regra para uma disciplina',
      body: `<div class="field"><label for="mxS">Disciplina</label><select id="mxS" name="subject" required>${A.subjectOptions('', '')}</select></div>
        <div class="field"><label for="mxY">Ano</label><select id="mxY" name="year">${[1, 2, 3, 4, 5, 6, 7, 8, 9].map((y) => `<option value="${y}">${y}.º ano</option>`).join('')}</select></div>
        <p class="hint">Começa com os valores do ano e podes ajustá-los a seguir.</p>`,
      ok: 'Continuar',
      onSubmit: async (form) => {
        const subject = form.subject.value, y = Number(form.year.value);
        const base = rules.find((r) => r.schoolYear === y && !r.subjectId);
        if (!subject || !base) throw new Error('Escolhe a disciplina e o ano.');
        if (!rules.some((r) => r.schoolYear === y && r.subjectId === subject)) {
          await A.rpc('admin_save_ai_mix_rule', { p_school_year: y, p_subject_id: subject,
            p_ranges: { mc: base.mc, tf: base.tf, short: base.short, open: base.open } });
        }
        return { subject, year: y };
      },
    });
    if (!year || year === true) return;
    await M.load(); M.render();
    edit(year.year, year.subject);
  }

  async function remove(id) {
    const r = rules.find((x) => x.id === id);
    if (!r || !confirm(`Apagar a regra de ${r.subjectName} no ${r.schoolYear}.º ano?\n\nVolta a valer a regra geral do ano.`)) return;
    try { await A.rpc('admin_delete_ai_mix_rule', { p_id: id }); await M.load(); M.render(); A.toast('ok', 'Regra apagada.'); }
    catch (e) { A.fail(e); }
  }

  async function saveModel() {
    try { const m = await A.rpc('admin_set_ai_models', { p_model: $('aiModel').value, p_fallback: $('aiFallback').value }); model = m.model || ''; fallback = m.fallback || ''; A.toast('ok', 'Modelos guardados.'); }
    catch (e) { A.fail(e); }
  }

  async function saveKey(value) {
    if (value === undefined || (value !== '' && !value.trim())) return A.toast('err', 'Cola a chave primeiro.');
    value = value.trim().replace(/^["']+|["']+$/g, '').trim();
    if (value && !/^[A-Za-z0-9_.-]{20,200}$/.test(value)) return A.toast('err', 'A chave tem de ter 20 a 200 caracteres (letras, números, ponto, hífen, sublinhado), sem espaços no meio.');
    try { keyStatus = await A.rpc('admin_set_ai_api_key', { p_key: value }); M.render(); A.toast('ok', value ? 'Chave guardada.' : 'Chave removida.'); }
    catch (e) { A.fail(e); }
  }

  M.init = () => {
    $('aiMixBox').addEventListener('click', (ev) => {
      if (ev.target.id === 'aiMixAdd') return add();
      if (ev.target.id === 'aiModelSave') return saveModel();
      if (ev.target.id === 'aiKeySave') return saveKey($('aiKey').value);
      if (ev.target.id === 'aiKeyDel') return confirm('Remover a chave guardada? Passa a valer o segredo do servidor, se existir.') && saveKey('');
      const b = ev.target.closest('[data-mix]');
      if (!b) return;
      if (b.dataset.mix === 'edit') edit(Number(b.dataset.year), b.dataset.subject || null);
      if (b.dataset.mix === 'del') remove(b.dataset.id);
    });
  };
})();
