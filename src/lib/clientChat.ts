"use client";

// Client-side OpenAI-compatible chat completion.
// Used when running inside the Capacitor native shell (no server available),
// and as a fallback for custom-API mode.

interface HistoryMsg {
  role: "user" | "assistant";
  content: string;
}

interface Args {
  systemPrompt: string;
  message: string;
  history: HistoryMsg[];
  apiKey: string;
  baseUrl: string;
  model: string;
  temperature: number;
  maxTokens: number;
  image?: { dataUrl: string; filename: string } | null;
}

export async function callOpenAIClient(args: Args): Promise<string> {
  const { systemPrompt, message, history, apiKey, baseUrl, model, temperature, maxTokens, image } =
    args;
  if (!apiKey) throw new Error("请先在设置中填写 API Key");

  const url = baseUrl.replace(/\/+$/, "") + "/chat/completions";
  const trimmed = (message ?? "").trim();
  const userText = image
    ? (trimmed || "（请根据附带的图片内容整理一篇笔记。）") +
      `\n\n[已附带图片，文件名为 ${image.filename}。请在笔记中结合图片内容整理，并用 ![](${image.filename}) 嵌入图片。]`
    : trimmed;

  const userContent: Array<
    | { type: "text"; text: string }
    | { type: "image_url"; image_url: { url: string } }
  > = image
    ? [
        { type: "text", text: userText },
        { type: "image_url", image_url: { url: image.dataUrl } },
      ]
    : [{ type: "text", text: userText }];

  const messages = [
    { role: "system", content: systemPrompt },
    ...history.map((h) => ({ role: h.role, content: h.content })),
    { role: "user", content: userContent },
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
      max_tokens: maxTokens,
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
