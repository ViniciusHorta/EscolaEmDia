import { buildPrompt, mixTotal, normalizeGenerated, sampleMix, type MixRule } from "./ai_worksheet.ts";

const assert = (c: unknown, m = "assertion failed") => { if (!c) throw new Error(m); };

const rule7: MixRule = { mc: [40, 50], tf: [25, 30], short: [10, 15], open: [5, 25] };
const rule1: MixRule = { mc: [45, 55], tf: [20, 30], short: [20, 30], open: [0, 0] };

Deno.test("sampleMix: soma sempre o total pedido e respeita [0,0]", () => {
  for (let n = 1; n <= 12; n++) {
    for (let i = 0; i < 500; i++) {
      const m = sampleMix(rule7, n);
      assert(mixTotal(m) === n, `soma ${JSON.stringify(m)} != ${n}`);
      assert(Object.values(m).every((v) => v >= 0));
      assert(sampleMix(rule1, n).open === 0, "1.º ano não tem abertas");
    }
  }
});

Deno.test("sampleMix: com 12 questões fica perto dos intervalos", () => {
  for (let i = 0; i < 500; i++) {
    const m = sampleMix(rule7, 12);
    assert(m.mc >= 4 && m.mc <= 7, `mc ${m.mc}`);
    assert(m.tf >= 2 && m.tf <= 5, `tf ${m.tf}`);
  }
});

Deno.test("normalizeGenerated aceita o formato certo e renumera", () => {
  const mix = { mc: 1, tf: 1, short: 1, open: 0 };
  const out = normalizeGenerated({
    instructions: "Olá!",
    questions: [
      { id: "x", type: "multiple-choice", prompt: "2+2?", options: [{ id: "1", text: "3" }, { id: "2", text: "4" }, { id: "3", text: "5" }], correctAnswer: "2" },
      { id: "y", type: "true_false", prompt: "O céu é azul.", correctAnswer: true },
      { id: "z", type: "written", prompt: "O gato bebe ____.", explanation: "leite" },
    ],
  }, mix);
  const q = out.questions as any[];
  assert(q[0].id === "q1" && q[0].correctAnswer === "b" && q[0].options[1].id === "b");
  assert(q[2].type === "written" && !("options" in q[2]));
});

Deno.test("normalizeGenerated rejeita distribuição errada e respostas inválidas", () => {
  const mix = { mc: 1, tf: 0, short: 0, open: 0 };
  const mc = { type: "multiple-choice", prompt: "?", options: [{ id: "a", text: "x" }, { id: "b", text: "y" }, { id: "c", text: "z" }], correctAnswer: "a" };
  normalizeGenerated({ questions: [mc] }, mix);
  for (const bad of [
    { questions: [{ ...mc, correctAnswer: "z" }] },
    { questions: [{ ...mc, type: "true_false", correctAnswer: "true" }] },
    { questions: [{ ...mc, options: [{ id: "a", text: "x" }, { id: "b", text: "x" }, { id: "c", text: "z" }] }] },
    { questions: [mc, mc] },
    { questions: [{ type: "written", prompt: "?" }] },
  ]) {
    let failed = false;
    try { normalizeGenerated(bad, mix); } catch { failed = true; }
    assert(failed, JSON.stringify(bad));
  }
});

Deno.test("buildPrompt menciona a distribuição", () => {
  const p = buildPrompt({ subject: "Matemática", topic: "Frações", year: 5, mix: { mc: 5, tf: 3, short: 2, open: 2 } });
  assert(p.includes("exatamente 12 perguntas") && p.includes("• 5 de escolha múltipla"));
});
