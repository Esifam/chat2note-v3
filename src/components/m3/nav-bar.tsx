"use client";

import { Users, MessageCircle, Settings } from "lucide-react";
import { useMoji } from "@/lib/store";
import { TabKey } from "@/lib/types";
import { cn } from "@/lib/utils";

const ITEMS: { key: TabKey; label: string; icon: typeof Users }[] = [
  { key: "address", label: "地址", icon: Users },
  { key: "chat", label: "聊天", icon: MessageCircle },
  { key: "settings", label: "设置", icon: Settings },
];

export function NavBar() {
  const activeTab = useMoji((s) => s.activeTab);
  const setActiveTab = useMoji((s) => s.setActiveTab);
  const openDefaultChat = useMoji((s) => s.openDefaultChat);
  const contacts = useMoji((s) => s.contacts);

  const handle = (key: TabKey) => {
    if (key === "chat") {
      if (contacts.length === 0) {
        setActiveTab("address");
        return;
      }
      openDefaultChat();
    } else {
      setActiveTab(key);
    }
  };

  return (
    <nav
      className="shrink-0 bg-surface-container border-t border-outline-variant/40 z-20"
      style={{ paddingBottom: "env(safe-area-inset-bottom)" }}
    >
      <div className="grid grid-cols-3 h-20">
        {ITEMS.map(({ key, label, icon: Icon }) => {
          const active = activeTab === key;
          return (
            <button
              key={key}
              type="button"
              onClick={() => handle(key)}
              className="state-layer flex flex-col items-center justify-center gap-1 text-on-surface-variant select-none"
              aria-current={active ? "page" : undefined}
            >
              <span
                className={cn(
                  "flex items-center justify-center h-8 w-16 rounded-full transition-colors",
                  active
                    ? "bg-secondary-container text-on-secondary-container"
                    : "text-on-surface-variant"
                )}
              >
                <Icon className="h-5 w-5" strokeWidth={active ? 2.4 : 2} />
              </span>
              <span
                className={cn(
                  "text-[11px] font-medium leading-none transition-colors",
                  active ? "text-on-surface" : "text-on-surface-variant"
                )}
              >
                {label}
              </span>
            </button>
          );
        })}
      </div>
    </nav>
  );
}
