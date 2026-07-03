"use client";

import { useEffect } from "react";
import { useMoji } from "@/lib/store";
import { AddressView } from "@/components/address/address-view";
import { ChatView } from "@/components/chat/chat-view";
import { SettingsView } from "@/components/settings/settings-view";
import { NavBar } from "@/components/m3/nav-bar";
import { NotebookPen } from "lucide-react";

export default function Home() {
  const hydrated = useMoji((s) => s.hydrated);
  const hydrate = useMoji((s) => s.hydrate);
  const activeTab = useMoji((s) => s.activeTab);
  const settings = useMoji((s) => s.settings);
  const applyTheme = useMoji((s) => s.applyTheme);

  useEffect(() => {
    void hydrate();
  }, [hydrate]);

  // react to system theme changes when in "system" mode
  useEffect(() => {
    if (typeof window === "undefined" || !window.matchMedia) return;
    const mq = window.matchMedia("(prefers-color-scheme: dark)");
    const handler = () => {
      if (useMoji.getState().settings.theme === "system") applyTheme();
    };
    mq.addEventListener?.("change", handler);
    return () => mq.removeEventListener?.("change", handler);
  }, [applyTheme, settings.theme]);

  return (
    <div className="app-backdrop min-h-[100dvh] flex justify-center">
      <div className="app-shell relative w-full max-w-md flex flex-col h-[100dvh] bg-surface overflow-hidden sm:shadow-2xl sm:my-0">
        {!hydrated ? (
          <Splash />
        ) : (
          <>
            <main className="flex-1 min-h-0 flex flex-col">
              {activeTab === "address" && <AddressView />}
              {activeTab === "chat" && <ChatView />}
              {activeTab === "settings" && <SettingsView />}
            </main>
            <NavBar />
          </>
        )}
      </div>
    </div>
  );
}

function Splash() {
  return (
    <div className="flex-1 flex flex-col items-center justify-center gap-4">
      <div className="h-20 w-20 rounded-3xl bg-primary flex items-center justify-center shadow-lg">
        <NotebookPen className="h-10 w-10 text-on-primary" />
      </div>
      <div className="flex items-center gap-2 text-on-surface-variant">
        <span className="h-2 w-2 rounded-full bg-primary animate-bounce" style={{ animationDelay: "0ms" }} />
        <span className="h-2 w-2 rounded-full bg-primary animate-bounce" style={{ animationDelay: "150ms" }} />
        <span className="h-2 w-2 rounded-full bg-primary animate-bounce" style={{ animationDelay: "300ms" }} />
      </div>
      <p className="text-sm text-on-surface-variant">Chat2note · 加载中</p>
    </div>
  );
}
