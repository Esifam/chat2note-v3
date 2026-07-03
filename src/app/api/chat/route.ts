import { NextRequest, NextResponse } from "next/server";

interface ChatBody {
  message: string;
  history?: { role: "user" | "assistant"; content: string }[];
  systemPrompt: string;
  useBuiltIn: boolean;
  apiKey?: string;
  baseUrl?: string;
  model?: string;
  temperature?: number;
  contactName?: string;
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
    useBuiltIn,
    apiKey,
    baseUrl,
    model,
    temperature = 0.6,
  } = body;

  if (!message || !message.trim()) {
    return NextResponse.json({ error: "消息不能为空" }, { status: 400 });
  }

  try {
    if (useBuiltIn) {
      const content = await callBuiltIn(systemPrompt, message, history, temperature);
      return NextResponse.json({ content });
    }
    const content = await callOpenAICompatible({
      systemPrompt,
      message,
      history,
      apiKey: apiKey || "",
      baseUrl: baseUrl || "https://api.openai.com/v1",
      model: model || "gpt-4o-mini",
      temperature,
    });
    return NextResponse.json({ content });
  } catch (e) {
    const msg = e instanceof Error ? e.message : String(e);
    return NextResponse.json({ error: msg }, { status: 500 });
  }
}

async function callBuiltIn(
  systemPrompt: string,
  message: string,
  history: { role: "user" | "assistant"; content: string }[],
  temperature: number
): Promise<string> {
  const ZAIModule = await import("z-ai-web-dev-sdk");
  const ZAI = (ZAIModule as unknown as { default: { create: () => Promise<unknown> } }).default;
  const zai = await ZAI.create();

  const messages = [
    { role: "assistant", content: systemPrompt },
    ...history.map((h) => ({ role: h.role, content: h.content })),
    { role: "user", content: message },
  ];

  const completion = await (
    zai as {
      chat: {
        completions: {
          create: (args: {
            messages: { role: string; content: string }[];
            thinking?: { type: string };
            temperature?: number;
          }) => Promise<{ choices: { message?: { content?: string } }[] }>;
        };
      };
    }
  ).chat.completions.create({
    messages,
    thinking: { type: "disabled" },
    temperature,
  });

  const content = completion?.choices?.[0]?.message?.content ?? "";
  if (!content.trim()) throw new Error("内置模型返回为空");
  return content;
}

async function callOpenAICompatible(args: {
  systemPrompt: string;
  message: string;
  history: { role: "user" | "assistant"; content: string }[];
  apiKey: string;
  baseUrl: string;
  model: string;
  temperature: number;
}): Promise<string> {
  const { systemPrompt, message, history, apiKey, baseUrl, model, temperature } = args;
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
    throw new Error(`模型请求失败 (${res.status}): ${detail || res.statusText}`);
  }

  const data = (await res.json()) as {
    choices?: { message?: { content?: string } }[];
  };
  const content = data?.choices?.[0]?.message?.content ?? "";
  if (!content.trim()) throw new Error("模型返回为空");
  return content;
}
