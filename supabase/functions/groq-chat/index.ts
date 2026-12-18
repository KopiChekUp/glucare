// Supabase Edge Function: proxy ke Groq API untuk AiGlo.
// API key Groq disimpan sebagai secret GROQ_API_KEY di Supabase,
// jadi tidak pernah ikut ke dalam aplikasi (APK/web).
// Hanya user yang sudah login yang bisa memanggil (token dicek ke Supabase Auth).

const GROQ_URL = "https://api.groq.com/openai/v1/chat/completions";
// llama-3.3-70b-versatile dimatikan Groq (16 Agustus 2026) untuk akun free/developer.
const MODEL = "openai/gpt-oss-120b";

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

const json = (data: unknown, status = 200) =>
  new Response(JSON.stringify(data), {
    status,
    headers: { ...cors, "Content-Type": "application/json" },
  });

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (req.method !== "POST") return json({ error: "Method not allowed" }, 405);

  // Pastikan pemanggil adalah user yang sudah login di GluCare.
  const auth = req.headers.get("Authorization") ?? "";
  const apikey = req.headers.get("apikey") ?? "";
  const userRes = await fetch(`${Deno.env.get("SUPABASE_URL")}/auth/v1/user`, {
    headers: { Authorization: auth, apikey },
  });
  if (!userRes.ok) return json({ error: "Harus login dulu" }, 401);

  const key = Deno.env.get("GROQ_API_KEY");
  if (!key) return json({ error: "GROQ_API_KEY belum diset di Supabase" }, 500);

  let input: Record<string, unknown>;
  try {
    input = await req.json();
  } catch {
    return json({ error: "Body harus JSON" }, 400);
  }

  const messages = input.messages;
  if (!Array.isArray(messages) || messages.length === 0 || messages.length > 100) {
    return json({ error: "messages tidak valid" }, 400);
  }

  // Aplikasi menampilkan teks polos, jadi minta model tidak memakai Markdown.
  const plainText = {
    role: "system",
    content:
      "Tulis jawaban sebagai teks biasa tanpa format Markdown: jangan pakai #, **, tabel, atau blok kode. " +
      "Untuk daftar, gunakan tanda • atau angka di awal baris. Jawab ringkas, maksimal sekitar 200 kata.",
  };

  // Model dikunci di server; klien hanya boleh atur beberapa parameter.
  const payload: Record<string, unknown> = {
    model: MODEL,
    messages: [plainText, ...messages],
    temperature: typeof input.temperature === "number" ? input.temperature : 0.7,
    // gpt-oss adalah model reasoning: token "berpikir" ikut dihitung, jadi beri ruang tambahan.
    max_tokens: Math.min((typeof input.max_tokens === "number" ? input.max_tokens : 1024) + 1024, 4096),
    reasoning_effort: "low",
  };
  if (input.response_format) payload.response_format = input.response_format;

  const res = await fetch(GROQ_URL, {
    method: "POST",
    headers: { Authorization: `Bearer ${key}`, "Content-Type": "application/json" },
    body: JSON.stringify(payload),
  });

  const text = await res.text();
  if (!res.ok) console.error("Groq error", res.status, text.slice(0, 500));
  return new Response(text, {
    status: res.status,
    headers: { ...cors, "Content-Type": "application/json" },
  });
});
