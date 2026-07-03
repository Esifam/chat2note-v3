"use client";

import { useEffect, useMemo, useRef, useState } from "react";
import {
  Send,
  MoreVertical,
  Trash2,
  FolderOpen,
  Star,
  MessageSquarePlus,
  UserPlus,
  ChevronDown,
  FolderCheck,
  AlertCircle,
  ImagePlus,
  X,
} from "lucide-react";
import { TopAppBar } from "@/components/m3/top-app-bar";
import { ContactAvatar } from "@/components/m3/avatar";
import { MessageBubble } from "./message-bubble";
import {
  DropdownMenu,
  DropdownMenuTrigger,
  DropdownMenuContent,
  DropdownMenuItem,
  DropdownMenuSeparator,
} from "@/components/ui/dropdown-menu";
import {
  AlertDialog,
  AlertDialogAction,
  AlertDialogCancel,
  AlertDialogContent,
  AlertDialogDescription,
  AlertDialogFooter,
  AlertDialogHeader,
  AlertDialogTitle,
} from "@/components/ui/alert-dialog";
import { useMoji } from "@/lib/store";
import { useToast } from "@/hooks/use-toast";
import type { Message } from "@/lib/types";
import { cn } from "@/lib/utils";

const EMPTY_MESSAGES: Message[] = [];

function pad(n: number) {
  return String(n).padStart(2, "0");
}
function timeLabel(ts: number) {
  const d = new Date(ts);
  return `${pad(d.getHours())}:${pad(d.getMinutes())}`;
}
function shouldShowSeparator(prev: number | undefined, cur: number) {
  if (!prev) return true;
  return cur - prev > 5 * 60 * 1000;
}

export function ChatView() {
  const activeContactId = useMoji((s) => s.activeContactId);
  const contacts = useMoji((s) => s.contacts);
  const messages = useMoji((s) =>
    activeContactId ? s.messagesByContact[activeContactId] ?? EMPTY_MESSAGES : EMPTY_MESSAGES
  );
  const sending = useMoji((s) => s.sending);
  const setActiveTab = useMoji((s) => s.setActiveTab);
  const sendMessage = useMoji((s) => s.sendMessage);
  const retryMessage = useMoji((s) => s.retryMessage);
  const deleteMessagePair = useMoji((s) => s.deleteMessagePair);
  const reSaveMd = useMoji((s) => s.reSaveMd);
  const clearChat = useMoji((s) => s.clearChat);
  const rebindFolder = useMoji((s) => s.rebindFolder);
  const setDefaultContact = useMoji((s) => s.setDefaultContact);
  const { toast } = useToast();
  const pendingShare = useMoji((s) => s.pendingShare);
  const consumePendingShare = useMoji((s) => s.consumePendingShare);

  const [text, setText] = useState("");
  const [editing, setEditing] = useState(false);
  const [confirmClear, setConfirmClear] = useState(false);
  const [deleteTarget, setDeleteTarget] = useState<{
    id: string;
    role: "user" | "assistant";
  } | null>(null);
  const [pendingImage, setPendingImage] = useState<{
    dataUrl: string;
    filename: string;
  } | null>(null);
  const fileInputRef = useRef<HTMLInputElement>(null);
  const scrollRef = useRef<HTMLDivElement>(null);
  const smallTaRef = useRef<HTMLTextAreaElement>(null);
  const editTaRef = useRef<HTMLTextAreaElement>(null);

  const contact = useMemo(
    () => contacts.find((c) => c.id === activeContactId) ?? null,
    [contacts, activeContactId]
  );

  // auto scroll to bottom
  useEffect(() => {
    const el = scrollRef.current;
    if (el) el.scrollTop = el.scrollHeight;
  }, [messages.length, sending]);

  // autosize the small textarea only when not in edit mode
  useEffect(() => {
    if (editing) return;
    const ta = smallTaRef.current;
    if (!ta) return;
    ta.style.height = "auto";
    ta.style.height = Math.min(ta.scrollHeight, 120) + "px";
  }, [text, editing]);

  // Consume a shared payload (from Android share / text selection) once.
  const shareConsumedRef = useRef<string | null>(null);
  useEffect(() => {
    if (!pendingShare) return;
    // Dedupe by a signature so we only consume once per payload.
    const sig = `${pendingShare.text ?? ""}|${pendingShare.imageDataUrl ? "img" : ""}`;
    if (shareConsumedRef.current === sig) return;
    shareConsumedRef.current = sig;
    if (pendingShare.text) {
      // eslint-disable-next-line react-hooks/set-state-in-effect
      setText(pendingShare.text);
      setEditing(true);
    }
    if (pendingShare.imageDataUrl) {
      setPendingImage({
        dataUrl: pendingShare.imageDataUrl,
        filename: `shared-${Date.now()}.png`,
      });
      setEditing(true);
    }
    consumePendingShare();
  }, [pendingShare, consumePendingShare]);

  const pickImage = () => fileInputRef.current?.click();

  const onImageChosen = (e: React.ChangeEvent<HTMLInputElement>) => {
    const file = e.target.files?.[0];
    e.target.value = "";
    if (!file) return;
    if (!file.type.startsWith("image/")) {
      toast({ title: "请选择图片文件", variant: "destructive" });
      return;
    }
    const reader = new FileReader();
    reader.onload = () => {
      const dataUrl = String(reader.result ?? "");
      const ext = file.type.includes("png")
        ? ".png"
        : file.type.includes("jpeg") || file.type.includes("jpg")
          ? ".jpg"
          : file.type.includes("webp")
            ? ".webp"
            : file.type.includes("gif")
              ? ".gif"
              : ".png";
      setPendingImage({
        dataUrl,
        filename: `pick-${Date.now()}${ext}`,
      });
      setEditing(true);
    };
    reader.readAsDataURL(file);
  };

  if (!contact) {
    return (
      <>
        <TopAppBar title="聊天" onBack={() => setActiveTab("address")} />
        <div className="flex-1 min-h-0 flex flex-col items-center justify-center px-6 text-center">
          <div className="h-16 w-16 rounded-3xl bg-primary-container flex items-center justify-center mb-4">
            <UserPlus className="h-8 w-8 text-on-primary-container" />
          </div>
          <h3 className="text-lg font-semibold text-on-surface">还没有联系人</h3>
          <p className="text-sm text-on-surface-variant mt-1 max-w-xs">
            先去「地址」添加一个联系人并绑定文件夹，再回到这里开始对话。
          </p>
          <button
            type="button"
            onClick={() => setActiveTab("address")}
            className="mt-5 h-11 px-6 rounded-full bg-primary text-on-primary font-medium state-layer inline-flex items-center gap-2"
          >
            <UserPlus className="h-5 w-5" /> 前往地址添加
          </button>
        </div>
      </>
    );
  }

  const doSend = () => {
    const t = text.trim();
    if (!t && !pendingImage) return;
    if (sending) return;
    const img = pendingImage;
    setText("");
    setEditing(false);
    setPendingImage(null);
    void sendMessage(t, img);
  };

  const handleSmallKey = (e: React.KeyboardEvent<HTMLTextAreaElement>) => {
    if (e.key === "Enter" && !e.shiftKey) {
      e.preventDefault();
      doSend();
    }
  };

  const handleEditKey = (e: React.KeyboardEvent<HTMLTextAreaElement>) => {
    // In edit mode, Enter inserts newline; Ctrl/Cmd+Enter sends.
    if (e.key === "Enter" && (e.ctrlKey || e.metaKey)) {
      e.preventDefault();
      doSend();
    }
    if (e.key === "Escape") {
      e.preventDefault();
      setEditing(false);
    }
  };

  const bindFolder = async () => {
    try {
      const ok = await rebindFolder(contact.id);
      if (ok) toast({ title: "已绑定文件夹", description: contact.name });
      // ok===false means user cancelled → no toast
    } catch (e) {
      toast({
        title: "无法绑定文件夹",
        description: e instanceof Error ? e.message : String(e),
        variant: "destructive",
      });
    }
  };

  return (
    <>
      <TopAppBar
        title={contact.name}
        subtitle={contact.fileAddress}
        onBack={() => setActiveTab("address")}
        actions={
          <DropdownMenu>
            <DropdownMenuTrigger asChild>
              <button
                type="button"
                aria-label="更多"
                className="state-layer h-10 w-10 rounded-full flex items-center justify-center text-on-surface"
              >
                <MoreVertical className="h-5 w-5" />
              </button>
            </DropdownMenuTrigger>
            <DropdownMenuContent align="end" className="rounded-xl w-44">
              {!contact.isDefault && (
                <DropdownMenuItem
                  onClick={() => {
                    void setDefaultContact(contact.id);
                    toast({ title: "已设为默认联系人" });
                  }}
                >
                  <Star className="h-4 w-4" /> 设为默认联系人
                </DropdownMenuItem>
              )}
              <DropdownMenuItem onClick={() => void bindFolder()}>
                <FolderOpen className="h-4 w-4" /> 重新绑定文件夹
              </DropdownMenuItem>
              <DropdownMenuSeparator />
              <DropdownMenuItem
                className="text-destructive focus:text-destructive"
                onClick={() => setConfirmClear(true)}
              >
                <Trash2 className="h-4 w-4" /> 清空聊天记录
              </DropdownMenuItem>
            </DropdownMenuContent>
          </DropdownMenu>
        }
      />

      <div className="flex-1 min-h-0 flex flex-col bg-surface-dim/40">
        <input
          ref={fileInputRef}
          type="file"
          accept="image/*"
          onChange={onImageChosen}
          className="hidden"
        />
        {editing ? (
          // Expanded editor: fills the entire area below the top app bar.
          <div className="flex-1 min-h-0 bg-surface-container flex flex-col">
            <div className="h-12 px-2 flex items-center gap-1 border-b border-outline-variant/40">
              <button
                type="button"
                onClick={() => setEditing(false)}
                className="state-layer h-9 px-3 rounded-full flex items-center gap-1 text-sm text-on-surface-variant"
              >
                <ChevronDown className="h-4 w-4" /> 收起
              </button>
              <span className="flex-1 text-center text-xs text-on-surface-variant">
                编辑中 · {text.length} 字 · Ctrl+Enter 发送 · Esc 收起
              </span>
              <button
                type="button"
                onClick={pickImage}
                aria-label="添加图片"
                className="state-layer h-9 w-9 rounded-full flex items-center justify-center text-on-surface-variant"
              >
                <ImagePlus className="h-5 w-5" />
              </button>
              <button
                type="button"
                onClick={doSend}
                disabled={(!text.trim() && !pendingImage) || sending}
                className="state-layer h-9 px-4 rounded-full flex items-center gap-1.5 text-sm font-semibold bg-primary text-on-primary disabled:opacity-40"
              >
                <Send className="h-4 w-4" /> 发送
              </button>
            </div>
            {pendingImage && (
              <div className="px-3 pt-3">
                <ImagePreview image={pendingImage.dataUrl} onRemove={() => setPendingImage(null)} />
              </div>
            )}
            <textarea
              ref={editTaRef}
              value={text}
              onChange={(e) => setText(e.target.value)}
              onKeyDown={handleEditKey}
              autoFocus
              placeholder="在此编辑长文本…"
              className="flex-1 min-h-0 resize-none bg-transparent text-on-surface placeholder:text-on-surface-variant px-4 py-3 text-[0.95rem] leading-relaxed outline-none scroll-thin"
            />
          </div>
        ) : (
          <>
            {/* messages */}
            <div ref={scrollRef} className="flex-1 min-h-0 overflow-y-auto scroll-thin py-3">
              {messages.length === 0 ? (
                <div className="h-full flex flex-col items-center justify-center text-center px-6">
                  <ContactAvatar contact={contact} size={64} />
                  <h3 className="mt-3 font-semibold text-on-surface">{contact.name}</h3>
                  <p className="text-xs text-on-surface-variant mt-1">
                    {contact.fileAddress}
                  </p>
                  <div className="mt-5 max-w-xs rounded-2xl bg-surface-container px-4 py-3 text-sm text-on-surface-variant">
                    <MessageSquarePlus className="h-5 w-5 mx-auto mb-1.5 text-primary" />
                    发送任意文字，AI 会按设置中的 Prompt 将其整理为 Obsidian Markdown 笔记并保存。
                  </div>
                </div>
              ) : (
                <div>
                  {messages.map((m, i) => {
                    const prev = messages[i - 1];
                    const showSep = shouldShowSeparator(prev?.createdAt, m.createdAt);
                    return (
                      <div key={m.id}>
                        {showSep && (
                          <div className="text-center my-2">
                            <span className="text-[11px] text-on-surface-variant/70 bg-surface-container/70 rounded-full px-2 py-0.5">
                              {timeLabel(m.createdAt)}
                            </span>
                          </div>
                        )}
                        <MessageBubble
                          message={m}
                          contact={contact}
                          onRetry={() => void retryMessage(m.id)}
                          onReSave={() => {
                            void reSaveMd(m.id);
                            toast({ title: "已重新保存到文件夹" });
                          }}
                          onDelete={() => {
                            setDeleteTarget({ id: m.id, role: m.role });
                          }}
                        />
                      </div>
                    );
                  })}
                </div>
              )}
            </div>

            {/* folder-bound banner */}
            {!contact.hasDirHandle && (
              <div className="shrink-0 mx-2 mb-1 rounded-xl bg-tertiary-container/70 px-3 py-2 flex items-center gap-2">
                <AlertCircle className="h-4 w-4 text-on-tertiary-container shrink-0" />
                <span className="text-xs text-on-tertiary-container flex-1 min-w-0">
                  未绑定文件夹，笔记将无法自动保存
                </span>
                <button
                  type="button"
                  onClick={() => void bindFolder()}
                  className="state-layer shrink-0 text-xs font-semibold text-on-tertiary-container bg-tertiary/20 rounded-full px-3 py-1"
                >
                  绑定
                </button>
              </div>
            )}
            {contact.hasDirHandle && (
              <div className="shrink-0 mx-2 mb-1 rounded-xl bg-primary-container/40 px-3 py-1.5 flex items-center gap-2">
                <FolderCheck className="h-3.5 w-3.5 text-on-primary-container shrink-0" />
                <span className="text-[11px] text-on-primary-container truncate flex-1">
                  已绑定 · {contact.fileAddress} · 笔记自动保存
                </span>
              </div>
            )}

            {/* collapsed single-line input */}
            <div className="shrink-0 bg-surface-container border-t border-outline-variant/40 px-2 py-2">
              {pendingImage && (
                <div className="mb-2">
                  <ImagePreview image={pendingImage.dataUrl} onRemove={() => setPendingImage(null)} />
                </div>
              )}
              <div className="flex items-end gap-2">
                <button
                  type="button"
                  onClick={pickImage}
                  aria-label="添加图片"
                  className="state-layer h-10 w-10 rounded-full flex items-center justify-center text-on-surface-variant shrink-0"
                >
                  <ImagePlus className="h-5 w-5" />
                </button>
                <textarea
                  ref={smallTaRef}
                  value={text}
                  onChange={(e) => setText(e.target.value)}
                  onKeyDown={handleSmallKey}
                  onFocus={() => setEditing(true)}
                  rows={1}
                  placeholder="输入内容，点击展开编辑…"
                  className="flex-1 min-w-0 resize-none rounded-2xl bg-surface-container-high text-on-surface placeholder:text-on-surface-variant px-3.5 py-2.5 text-[0.9rem] leading-relaxed outline-none border border-transparent focus:border-primary/40 max-h-[120px] scroll-thin"
                />
                <button
                  type="button"
                  onClick={doSend}
                  disabled={(!text.trim() && !pendingImage) || sending}
                  aria-label="发送"
                  className="state-layer h-10 w-10 rounded-full flex items-center justify-center bg-primary text-on-primary disabled:opacity-40 disabled:cursor-not-allowed shrink-0"
                >
                  <Send className="h-5 w-5" />
                </button>
              </div>
            </div>
          </>
        )}
      </div>

      <AlertDialog open={confirmClear} onOpenChange={setConfirmClear}>
        <AlertDialogContent className="rounded-2xl max-w-md">
          <AlertDialogHeader>
            <AlertDialogTitle>清空与「{contact.name}」的聊天记录？</AlertDialogTitle>
            <AlertDialogDescription>
              将删除本地保存的全部消息记录，已写入文件夹的 Markdown 文件不会被删除。
            </AlertDialogDescription>
          </AlertDialogHeader>
          <AlertDialogFooter>
            <AlertDialogCancel className="rounded-full">取消</AlertDialogCancel>
            <AlertDialogAction
              className="rounded-full bg-destructive text-white hover:bg-destructive/90"
              onClick={() => {
                void clearChat(contact.id);
                setConfirmClear(false);
              }}
            >
              清空
            </AlertDialogAction>
          </AlertDialogFooter>
        </AlertDialogContent>
      </AlertDialog>

      <AlertDialog
        open={!!deleteTarget}
        onOpenChange={(v) => !v && setDeleteTarget(null)}
      >
        <AlertDialogContent className="rounded-2xl max-w-md">
          <AlertDialogHeader>
            <AlertDialogTitle>删除这条消息？</AlertDialogTitle>
            <AlertDialogDescription>
              {deleteTarget?.role === "assistant"
                ? "将同时删除这条 AI 笔记回复与对应的用户提问，已写入文件夹的 Markdown 文件不会被删除。"
                : "将同时删除这条提问与对应的 AI 笔记回复，已写入文件夹的 Markdown 文件不会被删除。"}
            </AlertDialogDescription>
          </AlertDialogHeader>
          <AlertDialogFooter>
            <AlertDialogCancel className="rounded-full">取消</AlertDialogCancel>
            <AlertDialogAction
              className="rounded-full bg-destructive text-white hover:bg-destructive/90"
              onClick={() => {
                if (deleteTarget) void deleteMessagePair(deleteTarget.id);
                setDeleteTarget(null);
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

function ImagePreview({ image, onRemove }: { image: string; onRemove: () => void }) {
  return (
    <div className="relative inline-block rounded-xl overflow-hidden border border-outline-variant/60">
      <img
        src={image}
        alt="待发送图片"
        className="block max-h-40 max-w-full object-contain bg-surface-container-high"
      />
      <button
        type="button"
        onClick={onRemove}
        aria-label="移除图片"
        className="absolute top-1 right-1 h-7 w-7 rounded-full bg-scrim/70 text-white flex items-center justify-center"
      >
        <X className="h-4 w-4" />
      </button>
    </div>
  );
}
