"use client";

import { useMemo, useState } from "react";
import { Search, Plus, X, FolderOpen, Star, Trash2, FolderCheck, Inbox } from "lucide-react";
import { TopAppBar } from "@/components/m3/top-app-bar";
import { ContactAvatar } from "@/components/m3/avatar";
import { AddContactDialog } from "./add-contact-dialog";
import { ContextMenu, ContextMenuTrigger, ContextMenuContent, ContextMenuItem, ContextMenuSeparator } from "@/components/ui/context-menu";
import { AlertDialog, AlertDialogAction, AlertDialogCancel, AlertDialogContent, AlertDialogDescription, AlertDialogFooter, AlertDialogHeader, AlertDialogTitle } from "@/components/ui/alert-dialog";
import { useMoji } from "@/lib/store";
import { Contact } from "@/lib/types";
import { useToast } from "@/hooks/use-toast";
import { cn } from "@/lib/utils";

function formatTime(ts?: number) {
  if (!ts) return "";
  const d = new Date(ts);
  const now = new Date();
  const sameDay = d.toDateString() === now.toDateString();
  const pad = (n: number) => String(n).padStart(2, "0");
  if (sameDay) return `${pad(d.getHours())}:${pad(d.getMinutes())}`;
  const yesterday = new Date(now);
  yesterday.setDate(now.getDate() - 1);
  if (d.toDateString() === yesterday.toDateString()) return "昨天";
  return `${d.getMonth() + 1}/${d.getDate()}`;
}

export function AddressView() {
  const contacts = useMoji((s) => s.contacts);
  const openContact = useMoji((s) => s.openContact);
  const setDefaultContact = useMoji((s) => s.setDefaultContact);
  const rebindFolder = useMoji((s) => s.rebindFolder);
  const deleteContact = useMoji((s) => s.deleteContact);

  const { toast } = useToast();

  const [searching, setSearching] = useState(false);
  const [query, setQuery] = useState("");
  const [addOpen, setAddOpen] = useState(false);
  const [toDelete, setToDelete] = useState<Contact | null>(null);

  const filtered = useMemo(() => {
    const q = query.trim().toLowerCase();
    if (!q) return contacts;
    return contacts.filter(
      (c) =>
        c.name.toLowerCase().includes(q) ||
        c.fileAddress.toLowerCase().includes(q)
    );
  }, [contacts, query]);

  const handleRebind = async (c: Contact) => {
    const ok = await rebindFolder(c.id);
    toast({
      title: ok ? "已重新绑定文件夹" : "已取消",
      description: ok ? undefined : "未选择新文件夹",
    });
  };

  return (
    <>
      {searching ? (
        <header className="shrink-0 z-20 bg-surface-container/95 backdrop-blur border-b border-outline-variant/40">
          <div className="h-16 px-2 flex items-center gap-1">
            <div className="flex-1 min-w-0 flex items-center gap-2 px-3">
              <Search className="h-4 w-4 text-on-surface-variant shrink-0" />
              <input
                autoFocus
                value={query}
                onChange={(e) => setQuery(e.target.value)}
                placeholder="搜索联系人或地址"
                className="flex-1 min-w-0 bg-transparent outline-none text-on-surface placeholder:text-on-surface-variant"
              />
              {query && (
                <button
                  type="button"
                  onClick={() => setQuery("")}
                  className="state-layer h-6 w-6 rounded-full flex items-center justify-center text-on-surface-variant"
                >
                  <X className="h-4 w-4" />
                </button>
              )}
            </div>
            <button
              type="button"
              onClick={() => {
                setSearching(false);
                setQuery("");
              }}
              className="state-layer h-10 px-3 rounded-full text-primary text-sm font-medium"
            >
              取消
            </button>
          </div>
        </header>
      ) : (
        <TopAppBar
          title="地址"
          subtitle={`${contacts.length} 个联系人`}
          actions={
            <>
              <button
                type="button"
                onClick={() => setSearching(true)}
                aria-label="搜索"
                className="state-layer h-10 w-10 rounded-full flex items-center justify-center text-on-surface"
              >
                <Search className="h-5 w-5" />
              </button>
              <button
                type="button"
                onClick={() => setAddOpen(true)}
                aria-label="添加新地址"
                className="state-layer h-10 w-10 rounded-full flex items-center justify-center text-on-surface"
              >
                <Plus className="h-5 w-5" />
              </button>
            </>
          }
        />
      )}

      <div className="flex-1 min-h-0 overflow-y-auto scroll-thin bg-surface">
        {contacts.length === 0 ? (
          <EmptyState onAdd={() => setAddOpen(true)} />
        ) : filtered.length === 0 ? (
          <div className="flex flex-col items-center justify-center py-20 text-on-surface-variant">
            <Inbox className="h-10 w-10 mb-3 opacity-50" />
            <p className="text-sm">没有匹配的联系人</p>
          </div>
        ) : (
          <ul className="divide-y divide-outline-variant/30">
            {filtered.map((c) => (
              <ContextMenu key={c.id}>
                <ContextMenuTrigger asChild>
                  <li>
                    <button
                      type="button"
                      onClick={() => openContact(c.id)}
                      className="state-layer w-full flex items-center gap-3 px-4 py-3 text-left"
                    >
                      <ContactAvatar contact={c} size={48} />
                      <div className="flex-1 min-w-0">
                        <div className="flex items-center gap-1.5">
                          <span className="font-medium text-on-surface truncate">
                            {c.name}
                          </span>
                          {c.isDefault && (
                            <span className="shrink-0 inline-flex items-center gap-0.5 text-[10px] font-semibold text-primary bg-primary-container/60 px-1.5 py-0.5 rounded-full">
                              <Star className="h-2.5 w-2.5 fill-primary" />
                              默认
                            </span>
                          )}
                        </div>
                        <div className="flex items-center gap-1 text-xs text-on-surface-variant mt-0.5">
                          {c.hasDirHandle ? (
                            <FolderCheck className="h-3 w-3 shrink-0 text-primary" />
                          ) : (
                            <FolderOpen className="h-3 w-3 shrink-0" />
                          )}
                          <span className="truncate">{c.fileAddress}</span>
                        </div>
                        {c.lastMessage && (
                          <p className="text-xs text-on-surface-variant/80 truncate mt-0.5">
                            {c.lastMessage}
                          </p>
                        )}
                      </div>
                      <div className="shrink-0 text-[11px] text-on-surface-variant/70">
                        {formatTime(c.lastMessageAt)}
                      </div>
                    </button>
                  </li>
                </ContextMenuTrigger>
                <ContextMenuContent className="rounded-xl">
                  {!c.isDefault && (
                    <ContextMenuItem
                      onClick={() => {
                        void setDefaultContact(c.id);
                        toast({ title: "已设为默认联系人" });
                      }}
                    >
                      <Star className="h-4 w-4" /> 设为默认联系人
                    </ContextMenuItem>
                  )}
                  <ContextMenuItem onClick={() => void handleRebind(c)}>
                    <FolderOpen className="h-4 w-4" /> 重新绑定文件夹
                  </ContextMenuItem>
                  <ContextMenuSeparator />
                  <ContextMenuItem
                    className="text-destructive focus:text-destructive"
                    onClick={() => setToDelete(c)}
                  >
                    <Trash2 className="h-4 w-4" /> 删除联系人
                  </ContextMenuItem>
                </ContextMenuContent>
              </ContextMenu>
            ))}
          </ul>
        )}
      </div>

      <AddContactDialog open={addOpen} onOpenChange={setAddOpen} />

      <AlertDialog open={!!toDelete} onOpenChange={(v) => !v && setToDelete(null)}>
        <AlertDialogContent className="rounded-2xl max-w-md">
          <AlertDialogHeader>
            <AlertDialogTitle>删除「{toDelete?.name}」？</AlertDialogTitle>
            <AlertDialogDescription>
              将同时删除该联系人的所有聊天记录与已生成的笔记引用，且无法恢复。
            </AlertDialogDescription>
          </AlertDialogHeader>
          <AlertDialogFooter>
            <AlertDialogCancel className="rounded-full">取消</AlertDialogCancel>
            <AlertDialogAction
              className="rounded-full bg-destructive text-white hover:bg-destructive/90"
              onClick={() => {
                if (toDelete) void deleteContact(toDelete.id);
                setToDelete(null);
              }}
            >
              删除
            </AlertDialogAction>
          </AlertDialogFooter>
        </AlertDialogContent>
      </AlertDialog>
    </>
  );
}

function EmptyState({ onAdd }: { onAdd: () => void }) {
  return (
    <div className="flex flex-col items-center justify-center py-24 px-6 text-center">
      <div className="h-16 w-16 rounded-3xl bg-primary-container flex items-center justify-center mb-4">
        <Plus className="h-8 w-8 text-on-primary-container" />
      </div>
      <h3 className="text-lg font-semibold text-on-surface">还没有地址</h3>
      <p className="text-sm text-on-surface-variant mt-1 max-w-xs">
        添加一个联系人并绑定本地文件夹，每条消息都会被 AI 整理成 Obsidian Markdown 笔记。
      </p>
      <button
        type="button"
        onClick={onAdd}
        className="mt-5 h-11 px-6 rounded-full bg-primary text-on-primary font-medium state-layer inline-flex items-center gap-2"
      >
        <Plus className="h-5 w-5" /> 添加新地址
      </button>
    </div>
  );
}
