import { NextRequest, NextResponse } from "next/server";

interface ChatBody {
  message: string;
  history?: { role: "user" | "assistant"; content: string }[];
  systemPrompt: string;
  apiKey?: string;
  baseUrl?: string;
  model?: string;
  maxTokens?: number;
  temperature?: number;
  contactName?: string;
  image?: { dataUrl: string; filename: string } | null;
}

export const runtime = "nodejs";

export async function POST(req: NextRequest) {
  let body: ChatBody;
  try {
    body = await req.json();
  } catch {
    return NextResponse.json({ error: "无效的请求体" }, { status: 400 });
  }

  const {
    message,
    history = [],
    systemPrompt,
    apiKey,
    baseUrl,
    model,
    maxTokens = 2048,
    temperature = 0.6,
    image = null,
  } = body;

  if ((!message || !message.trim()) && !image) {
    return NextResponse.json({ error: "消息不能为空" }, { status: 400 });
  }

  try {
    const content = await callOpenAICompatible({
      systemPrompt,
      message,
      history,
      apiKey: apiKey || "",
      baseUrl: baseUrl || "https://api.openai.com/v1",
      model: model || "gpt-4o-mini",
      temperature,
      maxTokens,
      image,
    });
    return NextResponse.json({ content });
  } catch (e) {
    const msg = e instanceof Error ? e.message : String(e);
    return NextResponse.json({ error: msg }, { status: 500 });
  }
}

function buildUserText(message: string, image: ChatBody["image"]): string {
  const text = (message ?? "").trim();
  if (!image) return text;
  const base = text || "（请根据附带的图片内容整理一篇笔记。）";
  return (
    base +
    `\n\n[已附带图片，文件名为 ${image.filename}。请在笔记中结合图片内容整理，并用 ![](${image.filename}) 嵌入图片。]`
  );
}

async function callOpenAICompatible(args: {
  systemPrompt: string;
  message: string;
  history: { role: "user" | "assistant"; content: string }[];
  apiKey: string;
  baseUrl: string;
  model: string;
  temperature: number;
  maxTokens: number;
  image: ChatBody["image"];
}): Promise<string> {
  const { systemPrompt, message, history, apiKey, baseUrl, model, temperature, maxTokens, image } =
    args;
  if (!apiKey) throw new Error("请先在设置中填写 API Key");

  const url = baseUrl.replace(/\/+$/, "") + "/chat/completions";
  const userText = buildUserText(message, image);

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
    throw new Error(`模型请求失败 (${res.status}): ${detail || res.statusText}`);
  }

  const data = (await res.json()) as {
    choices?: { message?: { content?: string } }[];
  };
  const content = data?.choices?.[0]?.message?.content ?? "";
  if (!content.trim()) throw new Error("模型返回为空");
  return content;
}
