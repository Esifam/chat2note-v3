"use client";

import { useState } from "react";
import ReactMarkdown from "react-markdown";
import remarkGfm from "remark-gfm";
import remarkFrontmatter from "remark-frontmatter";
import {
  RotateCw,
  Save,
  Eye,
  Copy,
  Check,
  AlertTriangle,
  FileText,
  ChevronDown,
  ChevronUp,
  Trash2,
} from "lucide-react";
import { ContactAvatar } from "@/components/m3/avatar";
import {
  Dialog,
  DialogContent,
  DialogHeader,
  DialogTitle,
  DialogFooter,
  DialogClose,
} from "@/components/ui/dialog";
import { Button } from "@/components/ui/button";
import { Message, Contact } from "@/lib/types";
import { cn } from "@/lib/utils";

interface Props {
  message: Message;
  contact: Contact;
  onRetry: () => void;
  onReSave: () => void;
  onDelete: () => void;
}

function UserAvatar() {
  return (
    <div
      className="h-10 w-10 rounded-full flex items-center justify-center shrink-0 text-on-primary"
      style={{ background: "var(--primary)" }}
    >
      <svg viewBox="0 0 24 24" className="h-5 w-5 fill-current" aria-hidden>
        <path d="M12 12a4 4 0 100-8 4 4 0 000 8zm0 2c-4 0-8 2-8 5v1h16v-1c0-3-4-5-8-5z" />
      </svg>
    </div>
  );
}

function SendingDots() {
  return (
    <div className="flex items-center gap-1 py-1.5 px-1">
      {[0, 1, 2].map((i) => (
        <span
          key={i}
          className="h-2 w-2 rounded-full bg-on-surface-variant/60 animate-bounce"
          style={{ animationDelay: `${i * 0.15}s`, animationDuration: "1s" }}
        />
      ))}
      <span className="ml-1 text-xs text-on-surface-variant">正在整理笔记…</span>
    </div>
  );
}

export function MessageBubble({ message, contact, onRetry, onReSave, onDelete }: Props) {
  const [previewOpen, setPreviewOpen] = useState(false);
  const [copied, setCopied] = useState(false);
  const [expanded, setExpanded] = useState(false);

  const isUser = message.role === "user";

  const copy = async () => {
    try {
      await navigator.clipboard.writeText(message.content);
      setCopied(true);
      setTimeout(() => setCopied(false), 1500);
    } catch {
      /* ignore */
    }
  };

  if (isUser) {
    return (
      <div className="flex items-start gap-2 justify-end px-3 py-1.5">
        <div className="max-w-[78%]">
          {message.imagePreview && (
            <div className="mb-1 flex justify-end">
              <img
                src={message.imagePreview}
                alt={message.imagePath ?? "图片"}
                className="block max-h-60 max-w-full rounded-2xl rounded-br-md object-contain bg-surface-container-high shadow-sm"
              />
            </div>
          )}
          {message.content && (
            <div className="bg-primary-container text-on-primary-container rounded-2xl rounded-br-md px-3.5 py-2.5 shadow-sm">
              <p className="text-[0.9rem] leading-relaxed whitespace-pre-wrap break-words">
                {message.content}
              </p>
            </div>
          )}
          {message.imagePath && !message.content && (
            <span className="block text-right text-[11px] text-on-surface-variant mt-0.5 pr-1">
              {message.imagePath}
            </span>
          )}
        </div>
        <UserAvatar />
      </div>
    );
  }

  // assistant
  const isError = message.status === "error";
  const isSending = message.status === "sending";

  return (
    <div className="flex items-start gap-2 px-3 py-1.5">
      <ContactAvatar contact={contact} size={40} />
      <div className="max-w-[80%] min-w-0">
        <div
          className={cn(
            "bg-surface-container-high text-on-surface rounded-2xl rounded-bl-md px-3.5 py-2.5 shadow-sm",
            isError && "bg-error-container/40"
          )}
        >
          {isSending ? (
            <SendingDots />
          ) : isError ? (
            <div className="flex flex-col gap-2">
              <div className="flex items-center gap-1.5 text-sm text-error">
                <AlertTriangle className="h-4 w-4 shrink-0" />
                <span className="break-words">{message.error || "生成失败"}</span>
              </div>
            </div>
          ) : (
            <div className="relative">
              <div
                className={cn(
                  "md-body transition-all",
                  !expanded && "max-h-[240px] overflow-hidden"
                )}
              >
                <ReactMarkdown remarkPlugins={[remarkGfm, remarkFrontmatter]}>
                  {message.content}
                </ReactMarkdown>
              </div>
              {!expanded && (
                <button
                  type="button"
                  onClick={() => setExpanded(true)}
                  className="state-layer mt-1 inline-flex items-center gap-1 text-[11px] font-medium text-primary"
                >
                  展开完整笔记 <ChevronDown className="h-3 w-3" />
                </button>
              )}
              {expanded && (
                <button
                  type="button"
                  onClick={() => setExpanded(false)}
                  className="state-layer mt-1 inline-flex items-center gap-1 text-[11px] font-medium text-primary"
                >
                  收起 <ChevronUp className="h-3 w-3" />
                </button>
              )}
            </div>
          )}
        </div>

        {!isSending && !isError && (
          <div className="flex flex-wrap items-center gap-1 mt-1 px-1">
            {message.fileName && (
              <span className="inline-flex items-center gap-1 text-[11px] text-on-surface-variant bg-surface-container rounded-full px-2 py-0.5">
                <FileText className="h-3 w-3" />
                <span className="max-w-[160px] truncate">{message.fileName}</span>
                {message.saved ? (
                  <Check className="h-3 w-3 text-primary" />
                ) : (
                  <AlertTriangle className="h-3 w-3 text-error" />
                )}
              </span>
            )}
            <ActionBtn onClick={() => setPreviewOpen(true)} icon={Eye} label="查看" />
            <ActionBtn onClick={copy} icon={copied ? Check : Copy} label={copied ? "已复制" : "复制"} />
            <ActionBtn onClick={onReSave} icon={Save} label="重存" />
            <ActionBtn onClick={onRetry} icon={RotateCw} label="重试" />
            <ActionBtn onClick={onDelete} icon={Trash2} label="删除" danger />
          </div>
        )}

        {isError && (
          <div className="flex items-center gap-1 mt-1 px-1">
            <ActionBtn onClick={onRetry} icon={RotateCw} label="重试" />
            <ActionBtn onClick={onDelete} icon={Trash2} label="删除" danger />
          </div>
        )}
      </div>

      <Dialog open={previewOpen} onOpenChange={setPreviewOpen}>
        <DialogContent
          className="max-w-md rounded-2xl max-h-[85vh] flex flex-col"
          aria-describedby={undefined}
        >
          <DialogHeader>
            <DialogTitle className="flex items-center gap-2 text-on-surface">
              <FileText className="h-4 w-4 text-primary" />
              <span className="truncate">{message.fileName || "笔记预览"}</span>
            </DialogTitle>
          </DialogHeader>
          <div className="flex-1 min-h-0 overflow-y-auto scroll-thin rounded-xl bg-surface-container p-3">
            <div className="md-body">
              <ReactMarkdown remarkPlugins={[remarkGfm, remarkFrontmatter]}>
                {message.content}
              </ReactMarkdown>
            </div>
          </div>
          <DialogFooter className="gap-2 pt-3">
            <Button variant="ghost" className="rounded-full text-primary" onClick={copy}>
              {copied ? <Check className="h-4 w-4" /> : <Copy className="h-4 w-4" />}
              {copied ? "已复制" : "复制"}
            </Button>
            <DialogClose asChild>
              <Button
                className="rounded-full bg-primary text-on-primary hover:bg-primary/90"
                onClick={() => {
                  onReSave();
                }}
              >
                <Save className="h-4 w-4" /> 保存到文件夹
              </Button>
            </DialogClose>
          </DialogFooter>
        </DialogContent>
      </Dialog>
    </div>
  );
}

function ActionBtn({
  onClick,
  icon: Icon,
  label,
  danger,
}: {
  onClick: () => void;
  icon: typeof Eye;
  label: string;
  danger?: boolean;
}) {
  return (
    <button
      type="button"
      onClick={onClick}
      className={cn(
        "state-layer inline-flex items-center gap-1 h-7 px-2 rounded-full text-[11px]",
        danger
          ? "text-error hover:text-destructive"
          : "text-on-surface-variant hover:text-on-surface"
      )}
    >
      <Icon className="h-3 w-3" />
      {label}
    </button>
  );
}
