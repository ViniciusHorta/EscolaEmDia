// Aba «Avisos»: configuração do lembrete de engajamento (notification_settings) e resumo dos envios.
// Requer as migrations 202612110001 e 202612120001.
(() => {
  'use strict';
  const A = window.A, $ = A.$, esc = A.esc;
  const N = A.notifications = {};
  let settings = [], summary = [], loadError = null;

  const categoryLabel = {
    ficha_concluida: 'Ficha concluída',
    revisoes_pendentes: 'Revisões pendentes',
    lembrete_montar_ficha: 'Lembrete: montar ficha',
  };
  N.categoryLabel = categoryLabel;
  const labels = {
    engagement_enabled: 'Lembrete ligado',
    engagement_hour_lisbon: 'Hora do envio (Lisboa)',
    engagement_inactive_days: 'Dias sem montar ficha',
    engagement_min_interval_days: 'Dias entre lembretes',
    engagement_max_unanswered: 'Lembretes sem resposta (máx.)',
  };
  const help = {
    engagement_enabled: '1 = envia, 0 = pára já (o agendamento continua, mas não envia nada).',
    engagement_hour_lisbon: 'O envio corre de hora a hora e só dispara nesta hora (hora de Lisboa, acompanha o horário de verão).',
    engagement_inactive_days: 'Só recebe lembrete a família que não disponibilizou nenhuma ficha neste número de dias (e criada há mais que isso).',
    engagement_min_interval_days: 'Intervalo mínimo entre dois lembretes ao mesmo responsável.',
    engagement_max_unanswered: 'Depois de tantos lembretes seguidos sem a família montar uma ficha, deixa de avisar até montar uma.',
  };

  N.load = async () => {
    try {
      [settings, summary] = await Promise.all([A.rpc('admin_list_notification_settings'), A.rpc('admin_notification_summary')]);
      settings = settings || []; summary = summary || []; loadError = null;
    } catch (e) {
      settings = []; summary = [];
      loadError = `${e.message} — aplica as migrations 202612110001 e 202612120001.`;
    }
  };

  function valueText(s) {
    if (s.key === 'engagement_enabled') return s.value === 1 ? '<span class="badge ok">Ligado</span>' : '<span class="badge err">Desligado</span>';
    if (s.key === 'engagement_hour_lisbon') return `<b>${String(s.value).padStart(2, '0')}:00</b>`;
    return `<b>${s.value}</b>`;
  }

  N.render = () => {
    if (loadError) { $('notifBox').innerHTML = A.msg('err', esc(loadError)); $('notifSummary').innerHTML = ''; return; }
    $('notifBox').innerHTML = settings.length
      ? `<section><div style="overflow-x:auto"><table class="tbl"><thead><tr><th>Regra</th><th>Valor</th><th>O que faz</th><th>Margens</th><th>Atualizado</th><th></th></tr></thead>
          <tbody>${settings.map((s) => `<tr><td>${esc(labels[s.key] || s.key)}<div class="small muted"><code>${esc(s.key)}</code></div></td>
            <td>${valueText(s)}</td><td class="small">${esc(help[s.key] || s.description)}</td>
            <td class="small muted">${s.min}–${s.max}</td><td class="small muted">${A.fmtDate(s.updatedAt)}</td>
            <td class="actions"><button class="sm secondary" data-act="edit-notif" data-key="${esc(s.key)}">Editar</button></td></tr>`).join('')}</tbody></table></div></section>`
      : '<div class="empty">Sem regras configuradas.</div>';
    $('notifSummary').innerHTML = summary.length
      ? `<table class="tbl"><thead><tr><th>Categoria</th><th>Notificações</th><th>Entregues ao FCM</th><th>Recusadas</th><th>Último envio</th></tr></thead>
          <tbody>${summary.map((s) => `<tr><td>${esc(categoryLabel[s.category] || s.category)}</td><td>${s.notifications}</td>
            <td>${s.delivered}</td><td>${s.failed ? `<span class="badge warn">${s.failed}</span>` : 0}</td><td class="small muted">${A.fmtDate(s.last)}</td></tr>`).join('')}</tbody></table>`
      : '<div class="empty">Nenhuma notificação nos últimos 7 dias.</div>';
  };

  async function edit(key) {
    const st = settings.find((x) => x.key === key);
    if (!st) return;
    const ok = await A.dialog({
      title: `Alterar «${labels[key] || key}»`,
      body: `<p class="hint">${esc(help[key] || st.description)}</p>
        <div class="field"><label for="nValue">Valor (${st.min} a ${st.max})</label>
          <input id="nValue" name="settingValue" type="number" min="${st.min}" max="${st.max}" step="1" value="${st.value}" required></div>`,
      ok: 'Guardar',
      onSubmit: (form) => A.rpc('admin_set_notification_setting', { p_key: key, p_value: Number(form.settingValue.value) }),
    });
    if (!ok) return;
    A.toast('ok', ok.changed ? `${labels[key] || key}: ${ok.value}.` : 'Sem alterações.');
    await N.load(); N.render();
  }

  // Quantas famílias receberiam o lembrete agora, com as regras atuais (não envia nada).
  async function preview(btn) {
    btn.disabled = true;
    try {
      const plan = await A.rpc('engagement_reminder_plan', { p_ignore_hour: true });
      const n = (plan.families || []).length;
      $('notifPreview').innerHTML = A.msg(n ? 'warn' : 'ok',
        n ? `Com as regras atuais, <b>${n}</b> ${n === 1 ? 'família receberia' : 'famílias receberiam'} o lembrete (hoje, na hora configurada: ${String(plan.hourLisbon).padStart(2, '0')}:00 de Lisboa). Só recebe quem tem o app com avisos ligados.`
          : 'Nenhuma família receberia o lembrete com as regras atuais.');
    } catch (e) { $('notifPreview').innerHTML = A.msg('err', esc(e.message)); }
    btn.disabled = false;
  }

  N.init = () => {
    $('notifBox').addEventListener('click', (ev) => {
      const btn = ev.target.closest('button[data-act=edit-notif]');
      if (btn) edit(btn.dataset.key);
    });
    $('notifPreviewBtn').addEventListener('click', (ev) => preview(ev.currentTarget));
  };
})();
