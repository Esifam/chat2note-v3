"use client";

// Client-side OpenAI-compatible chat completion.
// Used when running inside the Capacitor native shell (no server available),
// and as a fallback for custom-API mode.

interface Args {
  systemPrompt: string;
  message: string;
  history: { role: "user" | "assistant"; content: string }[];
  apiKey: string;
  baseUrl: string;
  model: string;
  temperature: number;
}

export async function callOpenAIClient(args: Args): Promise<string> {
  const { systemPrompt, message, history, apiKey, baseUrl, model, temperature } =
    args;
  if (!apiKey) throw new Error("请先在设置中填写 API Key");

  const url = baseUrl.replace(/\/+$/, "") + "/chat/completions";
  const messages = [
    { role: "system", content: systemPrompt },
    ...history.map((h) => ({ role: h.role, content: h.content })),
    { role: "user", content: message },
  ];

  const res = await fetch(url, {
    method: "POST",
    headers: {
      "Content-Type": "application/json",
      Authorization: `Bearer ${apiKey}`,
    },
    body: JSON.stringify({
      model,
      messages,
      temperature,
      stream: false,
    }),
  });

  if (!res.ok) {
    const errText = await res.text().catch(() => "");
    let detail = errText;
    try {
      const j = JSON.parse(errText);
      detail = j?.error?.message || errText;
    } catch {
      /* keep raw */
    }
    throw new Error(
      `模型请求失败 (${res.status}): ${detail || res.statusText}`
    );
  }

  const data = (await res.json()) as {
    choices?: { message?: { content?: string } }[];
  };
  const content = data?.choices?.[0]?.message?.content ?? "";
  if (!content.trim()) throw new Error("模型返回为空");
  return content;
}
