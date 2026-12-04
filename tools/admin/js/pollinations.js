// Imagens com IA (Pollinations): chave, modelo e limite diário guardados só neste navegador (localStorage).
// Usa a API nova (gen.pollinations.ai) com a chave no cabeçalho; a antiga (image.pollinations.ai) ignora a chave.
// A API não diz quanto falta do saldo, por isso o admin conta as imagens que gera daqui contra um limite diário.
(() => {
  'use strict';
  const A = window.A, $ = A.$, esc = A.esc;
  const P = A.images = {};
  const API = 'https://gen.pollinations.ai';
  const LS = { cfg: 'escolaemdia.admin.pollinations', usage: 'escolaemdia.admin.pollinations.usage' };
  // FLUX 1.1 Pro: melhor traço e mais fiel à descrição (≈ 0,03 USD/imagem; o z-image custa ≈ 0,004).
  const DEFAULTS = { token: '', model: 'black-forest-labs/flux.1.1-pro', perDay: 50 };

  const read = (k, fallback) => { try { return JSON.parse(localStorage.getItem(k)) ?? fallback; } catch { return fallback; } };
  const write = (k, v) => { try { localStorage.setItem(k, JSON.stringify(v)); } catch { /* armazenamento bloqueado */ } };

  P.config = () => {
    const saved = read(LS.cfg, {});
    // Quem guardou a configuração com o antigo modelo por omissão (z-image) passa uma vez para o novo.
    if (saved && !saved.v2) { if (saved.model === 'z-image') delete saved.model; saved.v2 = true; write(LS.cfg, saved); }
    return { ...DEFAULTS, ...saved };
  };
  P.saveConfig = (patch) => { write(LS.cfg, { ...P.config(), ...patch }); A.gemini.renderBar(); };
  P.ready = () => !!P.config().token;

  // ---------- Uso (imagens geradas hoje, dia local) ----------
  const dayKey = (t = Date.now()) => new Date(t).toLocaleDateString('en-CA');
  function usage() {
    const list = read(LS.usage, []);
    const cut = Date.now() - 2 * 86400000;
    return Array.isArray(list) ? list.filter((t) => typeof t === 'number' && t > cut) : [];
  }
  P.today = () => usage().filter((t) => dayKey(t) === dayKey()).length;

  // ---------- API ----------
  async function errorMessage(res) {
    const data = await res.json().catch(() => null);
    const msg = data?.error?.message || data?.message || `HTTP ${res.status}`;
    if (res.status === 401 || res.status === 403) return 'Chave da Pollinations inválida ou sem acesso a este modelo (' + msg + ').';
    if (res.status === 402) return 'Sem saldo na Pollinations para este modelo (' + msg + ').';
    if (res.status === 429) return 'Limite de pedidos da Pollinations atingido. Tenta daqui a um minuto.';
    return 'Pollinations: ' + msg;
  }

  // Gera uma imagem quadrada a partir do prompt. Devolve um Blob (JPEG).
  P.generate = async (prompt) => {
    const c = P.config();
    if (!c.token) throw new Error('Configura primeiro a chave da Pollinations (Configurações › ✨ IA).');
    if (c.perDay && P.today() >= c.perDay) throw new Error(`Limite diário configurado atingido (${P.today()}/${c.perDay} imagens hoje). Aumenta-o em Configurações › ✨ IA.`);
    const seed = Math.floor(Math.random() * 1e9); // seed nova: «Gerar outra» dá uma imagem diferente
    const url = `${API}/image/${encodeURIComponent(prompt)}?model=${encodeURIComponent(c.model)}&width=1024&height=1024&seed=${seed}`;
    let res;
    try { res = await fetch(url, { headers: { Authorization: 'Bearer ' + c.token } }); }
    catch (e) { throw new Error('Sem ligação à Pollinations (' + e.message + ').'); }
    if (!res.ok) throw new Error(await errorMessage(res));
    const blob = await res.blob();
    if (!/^image\//.test(blob.type)) throw new Error('A Pollinations não devolveu uma imagem.');
    write(LS.usage, [...usage(), Date.now()]);
    A.gemini.renderBar();
    return blob;
  };

  P.listModels = async () => {
    const res = await fetch(`${API}/image/models`, { headers: { Authorization: 'Bearer ' + P.config().token } });
    if (!res.ok) throw new Error(await errorMessage(res));
    const list = await res.json();
    return (Array.isArray(list) ? list : [])
      .filter((m) => (m.output_modalities || []).includes('image') && !m.paid_only)
      .map((m) => ({ id: (m.aliases && m.aliases[0]) || m.name, label: m.title || m.name, price: m.pricing?.completionImageTokens }));
  };

  // ---------- Configurações › IA (secção Pollinations) ----------
  let models = null;

  P.render = () => {
    const box = $('imagesBox');
    if (!box) return;
    const c = P.config();
    const opt = (m) => `<option value="${esc(m.id)}" ${m.id === c.model ? 'selected' : ''}>${esc(m.label)} (${esc(m.id)})${m.price ? ` · ${esc(m.price)} pollen/imagem` : ''}</option>`;
    box.innerHTML = `<section>
      <div class="field"><label for="pToken">Chave (API key) da Pollinations</label>
        <input id="pToken" type="password" autocomplete="off" spellcheck="false" placeholder="${c.token ? '•••••••• (guardada neste navegador)' : 'sk_…'}"></div>
      <p class="hint">Cria-a em <b>enter.pollinations.ai</b>. Fica guardada <b>só neste navegador</b>, não vai para a base.</p>
      <div class="row">
        <button id="pSave">${c.token ? 'Trocar chave' : 'Guardar chave'}</button>
        ${c.token ? '<button id="pTest" class="secondary">Testar e carregar modelos</button><button id="pRemove" class="ghost">Remover chave</button>' : ''}
      </div>
      <div id="pMsg"></div>
    </section>
    <section>
      <h3 style="margin-top:0">Modelo e limite</h3>
      <div class="grid">
        <div class="field"><label for="pModel">Modelo de imagens</label>
          ${models ? `<select id="pModel">${models.map(opt).join('')}${models.some((m) => m.id === c.model) ? '' : `<option value="${esc(c.model)}" selected>${esc(c.model)}</option>`}</select>`
            : `<input id="pModel" value="${esc(c.model)}" spellcheck="false">`}</div>
        <div class="field"><label for="pPerDay">Imagens por dia (máximo)</label><input id="pPerDay" type="number" min="0" value="${c.perDay}"></div>
      </div>
      <p class="hint">O limite é contado <b>por este admin neste navegador</b> e recomeça à meia-noite. 0 = sem limite.</p>
      <div class="row"><button id="pSaveCfg" class="secondary">Guardar modelo e limite</button></div>
      <p class="hint mt" style="margin-top:14px">Hoje: <b>${P.today()}</b> imagem(ns) gerada(s)${c.perDay ? ` de ${c.perDay}` : ''}.</p>
    </section>`;
    $('pSave').onclick = () => {
      const v = $('pToken').value.trim();
      if (!v) { $('pMsg').innerHTML = A.msg('err', 'Cola a chave.'); return; }
      P.saveConfig({ token: v }); models = null; P.render(); A.toast('ok', 'Chave guardada neste navegador.');
    };
    if ($('pTest')) $('pTest').onclick = async () => {
      $('pMsg').innerHTML = A.msg('warn', 'A testar…');
      try { models = await P.listModels(); P.render(); $('pMsg').innerHTML = A.msg('ok', `Ligado ✓ ${models.length} modelo(s) de imagem.`); }
      catch (e) { $('pMsg').innerHTML = A.msg('err', esc(e.message)); }
    };
    if ($('pRemove')) $('pRemove').onclick = () => {
      if (!confirm('Remover a chave da Pollinations deste navegador?')) return;
      P.saveConfig({ token: '' }); models = null; P.render();
    };
    $('pSaveCfg').onclick = () => {
      const model = $('pModel').value.trim() || DEFAULTS.model;
      P.saveConfig({ model, perDay: Math.max(0, Number($('pPerDay').value) || 0) });
      P.render(); A.toast('ok', 'Configuração das imagens guardada.');
    };
  };
})();
