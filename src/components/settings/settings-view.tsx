"use client";

import { useState } from "react";
import {
  Sparkles,
  KeyRound,
  Server,
  Cpu,
  Thermometer,
  ScrollText,
  Star,
  Palette,
  RotateCcw,
  Info,
  CheckCircle2,
  Loader2,
  Sun,
  Moon,
  Monitor,
} from "lucide-react";
import { TopAppBar } from "@/components/m3/top-app-bar";
import { Input } from "@/components/ui/input";
import { Label } from "@/components/ui/label";
import { Textarea } from "@/components/ui/textarea";
import { Switch } from "@/components/ui/switch";
import { Slider } from "@/components/ui/slider";
import { Button } from "@/components/ui/button";
import { useMoji } from "@/lib/store";
import { DEFAULT_SYSTEM_PROMPT } from "@/lib/types";
import { THEME_PRESETS, hexToHue, hueToHex } from "@/lib/theme";
import { useToast } from "@/hooks/use-toast";
import { cn } from "@/lib/utils";

export function SettingsView() {
  const settings = useMoji((s) => s.settings);
  const contacts = useMoji((s) => s.contacts);
  const saveSettings = useMoji((s) => s.saveSettings);
  const setDefaultContact = useMoji((s) => s.setDefaultContact);
  const { toast } = useToast();

  const [testing, setTesting] = useState(false);
  const [hexInput, setHexInput] = useState(() => hueToHex(settings.themeHue));

  const testConnection = async () => {
    setTesting(true);
    try {
      const res = await fetch("/api/chat", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({
          message: "请回复：连接成功",
          history: [],
          systemPrompt: "你是一个测试助手，请用一句话确认连接正常。",
          useBuiltIn: settings.useBuiltIn,
          apiKey: settings.apiKey,
          baseUrl: settings.baseUrl,
          model: settings.model,
          temperature: 0.2,
        }),
      });
      const data = (await res.json()) as { content?: string; error?: string };
      if (!res.ok || data.error) throw new Error(data.error || `HTTP ${res.status}`);
      toast({
        title: "连接成功",
        description: data.content?.slice(0, 60),
      });
    } catch (e) {
      toast({
        title: "连接失败",
        description: e instanceof Error ? e.message : String(e),
        variant: "destructive",
      });
    } finally {
      setTesting(false);
    }
  };

  return (
    <>
      <TopAppBar title="设置" />

      <div className="flex-1 min-h-0 overflow-y-auto scroll-thin bg-surface px-4 py-4 space-y-4">
        {/* Model */}
        <Section icon={Cpu} title="模型">
          <div className="rounded-2xl bg-surface-container p-3 flex items-start gap-3">
            <Switch
              checked={settings.useBuiltIn}
              onCheckedChange={(v) => saveSettings({ useBuiltIn: v })}
            />
            <div className="flex-1">
              <div className="text-sm font-medium text-on-surface">使用内置模型</div>
              <p className="text-xs text-on-surface-variant mt-0.5">
                开启后无需配置 API Key，开箱即用；关闭后使用自定义 OpenAI 兼容接口。
              </p>
            </div>
          </div>

          {!settings.useBuiltIn && (
            <div className="space-y-3 mt-3">
              <Field icon={KeyRound} label="API Key">
                <Input
                  type="password"
                  value={settings.apiKey}
                  onChange={(e) => saveSettings({ apiKey: e.target.value })}
                  placeholder="sk-..."
                  className="rounded-xl"
                  autoComplete="off"
                />
              </Field>
              <Field icon={Server} label="Base URL">
                <Input
                  value={settings.baseUrl}
                  onChange={(e) => saveSettings({ baseUrl: e.target.value })}
                  placeholder="https://api.openai.com/v1"
                  className="rounded-xl"
                />
              </Field>
              <Field icon={Cpu} label="模型">
                <Input
                  value={settings.model}
                  onChange={(e) => saveSettings({ model: e.target.value })}
                  placeholder="gpt-4o-mini"
                  className="rounded-xl"
                />
              </Field>
            </div>
          )}

          <Field icon={Thermometer} label={`随机性 (Temperature) · ${settings.temperature.toFixed(1)}`}>
            <Slider
              value={[settings.temperature]}
              onValueChange={([v]) => saveSettings({ temperature: v })}
              min={0}
              max={1}
              step={0.1}
              className="mt-2"
            />
          </Field>

          <Button
            variant="ghost"
            onClick={testConnection}
            disabled={testing}
            className="w-full mt-2 rounded-full bg-secondary-container text-on-secondary-container hover:bg-secondary-container/80"
          >
            {testing ? (
              <Loader2 className="h-4 w-4 animate-spin" />
            ) : (
              <CheckCircle2 className="h-4 w-4" />
            )}
            {testing ? "测试中…" : "测试连接"}
          </Button>
        </Section>

        {/* Prompt */}
        <Section icon={ScrollText} title="整理 Prompt">
          <div className="relative">
            <Textarea
              value={settings.systemPrompt}
              onChange={(e) => saveSettings({ systemPrompt: e.target.value })}
              className="rounded-xl min-h-[180px] resize-y text-[0.85rem] leading-relaxed"
              placeholder="定义 AI 如何把你的消息整理成 Obsidian Markdown 笔记…"
            />
            <button
              type="button"
              onClick={() => {
                saveSettings({ systemPrompt: DEFAULT_SYSTEM_PROMPT });
                toast({ title: "已恢复默认 Prompt" });
              }}
              className="absolute top-2 right-2 inline-flex items-center gap-1 text-[11px] text-primary bg-surface-container-high/80 rounded-full px-2 py-1 state-layer"
            >
              <RotateCcw className="h-3 w-3" /> 恢复默认
            </button>
          </div>
          <p className="text-xs text-on-surface-variant mt-2">
            每条发送的消息都会附带此 Prompt 交给模型，输出即为保存的 Markdown 内容。
          </p>
        </Section>

        {/* Default contact */}
        <Section icon={Star} title="默认联系人">
          {contacts.length === 0 ? (
            <p className="text-sm text-on-surface-variant">暂无联系人，请先在「地址」中添加。</p>
          ) : (
            <div className="space-y-1">
              {contacts.map((c) => (
                <button
                  key={c.id}
                  type="button"
                  onClick={() => {
                    void setDefaultContact(c.id);
                    toast({ title: `默认联系人：${c.name}` });
                  }}
                  className={cn(
                    "w-full flex items-center gap-3 px-3 py-2.5 rounded-xl state-layer text-left",
                    c.isDefault ? "bg-primary-container/50" : "hover:bg-surface-container-high"
                  )}
                >
                  <span className="text-xl">{c.emoji}</span>
                  <div className="flex-1 min-w-0">
                    <div className="text-sm font-medium text-on-surface truncate">{c.name}</div>
                    <div className="text-xs text-on-surface-variant truncate">{c.fileAddress}</div>
                  </div>
                  {c.isDefault && <CheckCircle2 className="h-5 w-5 text-primary shrink-0" />}
                </button>
              ))}
            </div>
          )}
        </Section>

        {/* Theme */}
        <Section icon={Palette} title="外观">
          <div className="grid grid-cols-3 gap-2">
            <ThemeCard
              active={settings.theme === "light"}
              onClick={() => saveSettings({ theme: "light" })}
              icon={Sun}
              label="浅色"
            />
            <ThemeCard
              active={settings.theme === "dark"}
              onClick={() => saveSettings({ theme: "dark" })}
              icon={Moon}
              label="深色"
            />
            <ThemeCard
              active={settings.theme === "system"}
              onClick={() => saveSettings({ theme: "system" })}
              icon={Monitor}
              label="跟随系统"
            />
          </div>
        </Section>

        {/* Theme color */}
        <Section icon={Palette} title="主题色">
          <p className="text-xs text-on-surface-variant mb-3 px-1">
            选择一个预设或自定义颜色，整个应用的强调色（按钮、图标、已选状态）会随之变化。
          </p>
          <div className="grid grid-cols-4 gap-2 mb-3">
            {THEME_PRESETS.map((p) => {
              const active = Math.round(settings.themeHue) === p.hue;
              return (
                <button
                  key={p.hue}
                  type="button"
                  onClick={() => {
                    saveSettings({ themeHue: p.hue });
                    setHexInput(hueToHex(p.hue));
                  }}
                  className={cn(
                    "flex flex-col items-center gap-1.5 py-2.5 rounded-2xl state-layer border-2",
                    active
                      ? "border-primary bg-primary-container/40"
                      : "border-transparent bg-surface-container"
                  )}
                >
                  <span
                    className="h-7 w-7 rounded-full ring-1 ring-black/10"
                    style={{ background: p.swatch }}
                  />
                  <span
                    className={cn(
                      "text-[11px] font-medium",
                      active ? "text-on-surface" : "text-on-surface-variant"
                    )}
                  >
                    {p.name}
                  </span>
                </button>
              );
            })}
          </div>

          <div className="rounded-2xl bg-surface-container p-3 space-y-3">
            <div className="flex items-center gap-3">
              <label
                className="relative h-11 w-11 rounded-full overflow-hidden ring-1 ring-black/10 shrink-0 cursor-pointer"
                style={{ background: hueToHex(settings.themeHue) }}
                title="点击取色"
              >
                <input
                  type="color"
                  value={hueToHex(settings.themeHue)}
                  onInput={(e) =>
                    saveSettings({ themeHue: hexToHue(e.currentTarget.value) })
                  }
                  onChange={(e) =>
                    saveSettings({ themeHue: hexToHue(e.currentTarget.value) })
                  }
                  className="absolute inset-0 opacity-0 cursor-pointer"
                  aria-label="自定义颜色"
                />
              </label>
              <div className="flex-1 min-w-0">
                <div className="text-sm font-medium text-on-surface">取色器</div>
                <p className="text-xs text-on-surface-variant mt-0.5">
                  点击色块拖动取色，松开即应用 · 当前色相 {Math.round(settings.themeHue)}°
                </p>
              </div>
              <span className="text-xs font-mono text-on-surface-variant bg-surface-container-high rounded-full px-2.5 py-1">
                {hueToHex(settings.themeHue).toUpperCase()}
              </span>
            </div>

            <div className="flex items-center gap-2">
              <Input
                value={hexInput}
                onChange={(e) => setHexInput(e.target.value)}
                placeholder="#1f7a47"
                className="flex-1 rounded-xl font-mono text-sm"
                maxLength={7}
              />
              <Button
                variant="ghost"
                onClick={() => {
                  const h = hexToHue(hexInput.trim());
                  if (Number.isFinite(h)) {
                    saveSettings({ themeHue: h });
                    toast({ title: "已应用主题色" });
                  } else {
                    toast({ title: "请输入有效的十六进制颜色", variant: "destructive" });
                  }
                }}
                className="rounded-full bg-primary-container text-on-primary-container hover:bg-primary-container/80"
              >
                应用
              </Button>
            </div>
          </div>
        </Section>

        {/* About */}
        <Section icon={Info} title="关于">
          <div className="space-y-1.5 text-sm">
            <Row label="应用" value="墨记 · AI 笔记助手" />
            <Row label="版本" value="1.0.0" />
            <Row label="存储" value="本地 IndexedDB" />
            <p className="text-xs text-on-surface-variant pt-1">
              一款微信风格的 AI 笔记应用。每个联系人对应一个本地文件夹地址，发送的文字会被
              AI 按设置 Prompt 整理为 Obsidian Markdown 笔记并写入该地址。
            </p>
          </div>
        </Section>

        <div className="h-2" />
      </div>
    </>
  );
}

function Section({
  icon: Icon,
  title,
  children,
}: {
  icon: typeof Cpu;
  title: string;
  children: React.ReactNode;
}) {
  return (
    <section className="rounded-3xl bg-surface-container-low p-4">
      <h2 className="flex items-center gap-2 text-sm font-semibold text-on-surface-variant mb-3 px-1">
        <Icon className="h-4 w-4" />
        {title}
      </h2>
      {children}
    </section>
  );
}

function Field({
  icon: Icon,
  label,
  children,
}: {
  icon: typeof Cpu;
  label: string;
  children: React.ReactNode;
}) {
  return (
    <div className="space-y-1.5">
      <Label className="flex items-center gap-1.5 text-xs text-on-surface-variant">
        <Icon className="h-3.5 w-3.5" />
        {label}
      </Label>
      {children}
    </div>
  );
}

function ThemeCard({
  active,
  onClick,
  icon: Icon,
  label,
}: {
  active: boolean;
  onClick: () => void;
  icon: typeof Sun;
  label: string;
}) {
  return (
    <button
      type="button"
      onClick={onClick}
      className={cn(
        "flex flex-col items-center gap-1.5 py-3 rounded-2xl state-layer border",
        active
          ? "bg-primary-container text-on-primary-container border-primary"
          : "bg-surface-container text-on-surface-variant border-transparent"
      )}
    >
      <Icon className="h-5 w-5" />
      <span className="text-xs font-medium">{label}</span>
    </button>
  );
}

function Row({ label, value }: { label: string; value: string }) {
  return (
    <div className="flex items-center justify-between">
      <span className="text-on-surface-variant">{label}</span>
      <span className="text-on-surface font-medium">{value}</span>
    </div>
  );
}
