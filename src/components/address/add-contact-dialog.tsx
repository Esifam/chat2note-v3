"use client";

import { useState } from "react";
import {
  Dialog,
  DialogContent,
  DialogHeader,
  DialogTitle,
  DialogFooter,
  DialogClose,
} from "@/components/ui/dialog";
import { Input } from "@/components/ui/input";
import { Label } from "@/components/ui/label";
import { Switch } from "@/components/ui/switch";
import { Button } from "@/components/ui/button";
import { ScrollArea } from "@/components/ui/scroll-area";
import {
  FolderCheck,
  Sparkles,
  FolderOpen,
  CheckCircle2,
  AlertCircle,
} from "lucide-react";
import { useMoji } from "@/lib/store";
import { AVATAR_EMOJIS } from "@/lib/types";
import { fsSupported, pickDirectory } from "@/lib/fileSystem";
import { isNativePlatform } from "@/lib/native-fs";
import { useToast } from "@/hooks/use-toast";
import { cn } from "@/lib/utils";

interface Props {
  open: boolean;
  onOpenChange: (v: boolean) => void;
}

export function AddContactDialog({ open, onOpenChange }: Props) {
  const addContact = useMoji((s) => s.addContact);
  const { toast } = useToast();

  const [name, setName] = useState("");
  const [emoji, setEmoji] = useState(AVATAR_EMOJIS[0]);
  const [fileAddress, setFileAddress] = useState("");
  const [dirHandle, setDirHandle] = useState<FileSystemDirectoryHandle | null>(null);
  const [makeDefault, setMakeDefault] = useState(false);

  const native = isNativePlatform();
  const supported = native || fsSupported();

  const reset = () => {
    setName("");
    setEmoji(AVATAR_EMOJIS[0]);
    setFileAddress("");
    setDirHandle(null);
    setMakeDefault(false);
  };

  const handlePickFolder = async () => {
    try {
      const handle = await pickDirectory();
      if (handle) {
        setDirHandle(handle);
        if (!fileAddress) setFileAddress(handle.name);
        toast({ title: "已选择文件夹", description: handle.name });
      }
    } catch (e) {
      toast({
        title: "选择文件夹失败",
        description:
          e instanceof Error ? e.message : "请在浏览器中打开本应用后再选择文件夹。",
        variant: "destructive",
      });
    }
  };

  const handleSave = async () => {
    if (!name.trim()) {
      toast({ title: "请填写联系人名称", variant: "destructive" });
      return;
    }
    try {
      const c = await addContact({
        name,
        emoji,
        fileAddress,
        dirHandle,
        makeDefault,
      });
      toast({
        title: "已添加地址",
        description: c.hasDirHandle
          ? `已绑定文件夹：${c.fileAddress}，笔记将自动保存`
          : "未绑定文件夹，请点击聊天页横幅绑定",
      });
      reset();
      onOpenChange(false);
    } catch (e) {
      toast({
        title: "添加失败",
        description: e instanceof Error ? e.message : String(e),
        variant: "destructive",
      });
    }
  };

  return (
    <Dialog
      open={open}
      onOpenChange={(v) => {
        if (!v) reset();
        onOpenChange(v);
      }}
    >
      <DialogContent
        className="max-w-md rounded-2xl"
        aria-describedby={undefined}
      >
        <DialogHeader>
          <DialogTitle className="flex items-center gap-2 text-on-surface">
            <Sparkles className="h-5 w-5 text-primary" />
            添加新地址
          </DialogTitle>
        </DialogHeader>

        <div className="space-y-4">
          <div className="space-y-1.5">
            <Label htmlFor="contact-name">名称</Label>
            <Input
              id="contact-name"
              value={name}
              onChange={(e) => setName(e.target.value)}
              placeholder="例如：读书笔记 / 工作日志"
              className="rounded-xl"
              autoFocus
            />
          </div>

          <div className="space-y-1.5">
            <Label>头像</Label>
            <ScrollArea className="h-20 rounded-xl border border-outline-variant/60 p-1">
              <div className="grid grid-cols-8 gap-1 p-1">
                {AVATAR_EMOJIS.map((e) => (
                  <button
                    key={e}
                    type="button"
                    onClick={() => setEmoji(e)}
                    className={cn(
                      "h-8 w-8 rounded-lg flex items-center justify-center text-lg state-layer",
                      emoji === e
                        ? "bg-primary-container ring-2 ring-primary"
                        : "hover:bg-surface-container-high"
                    )}
                  >
                    {e}
                  </button>
                ))}
              </div>
            </ScrollArea>
          </div>

          {/* Folder binding — prominent */}
          <div className="space-y-1.5">
            <Label>本地文件地址</Label>
            {native ? (
              <div className="w-full flex items-center gap-3 rounded-2xl border-2 border-primary bg-primary-container/40 p-4">
                <div className="h-11 w-11 rounded-xl flex items-center justify-center shrink-0 bg-primary text-on-primary">
                  <FolderCheck className="h-6 w-6" />
                </div>
                <div className="flex-1 min-w-0">
                  <div className="text-sm font-semibold text-on-surface truncate">
                    文档/{name.trim() || "联系人名"}
                  </div>
                  <div className="text-xs text-on-surface-variant mt-0.5">
                    App 内自动绑定：笔记将保存到设备「文档」目录下该联系人的子文件夹。
                  </div>
                </div>
                <CheckCircle2 className="h-5 w-5 text-primary shrink-0" />
              </div>
            ) : (
              <button
                type="button"
                onClick={handlePickFolder}
                disabled={!supported}
                className={cn(
                  "w-full flex items-center gap-3 rounded-2xl border-2 border-dashed p-4 text-left state-layer transition-colors",
                  dirHandle
                    ? "border-primary bg-primary-container/40"
                    : "border-outline-variant bg-surface-container hover:border-primary/50",
                  !supported && "opacity-60 cursor-not-allowed"
                )}
              >
                <div
                  className={cn(
                    "h-11 w-11 rounded-xl flex items-center justify-center shrink-0",
                    dirHandle
                      ? "bg-primary text-on-primary"
                      : "bg-surface-container-high text-on-surface-variant"
                  )}
                >
                  {dirHandle ? (
                    <FolderCheck className="h-6 w-6" />
                  ) : (
                    <FolderOpen className="h-6 w-6" />
                  )}
                </div>
                <div className="flex-1 min-w-0">
                  <div className="text-sm font-semibold text-on-surface truncate">
                    {dirHandle ? dirHandle.name : "点击选择本地文件夹"}
                  </div>
                  <div className="text-xs text-on-surface-variant mt-0.5">
                    {dirHandle
                      ? "笔记将自动保存到此处（适合 Obsidian 库）"
                      : supported
                        ? "每条消息生成的 Markdown 会自动写入该文件夹"
                        : "当前浏览器不支持，请用 Chrome/Edge 打开"}
                  </div>
                </div>
                {dirHandle && (
                  <CheckCircle2 className="h-5 w-5 text-primary shrink-0" />
                )}
              </button>
            )}
            {!native && !supported && (
              <p className="flex items-start gap-1.5 text-[11px] text-on-surface-variant mt-1">
                <AlertCircle className="h-3.5 w-3.5 shrink-0 mt-0.5" />
                文件夹写入需 Chromium 内核浏览器（Chrome/Edge），iOS Safari 暂不支持。
              </p>
            )}
          </div>

          <div className="space-y-1.5">
            <Label htmlFor="file-addr">地址标签（可选）</Label>
            <Input
              id="file-addr"
              value={fileAddress}
              onChange={(e) => setFileAddress(e.target.value)}
              placeholder="仅作显示标签，默认使用文件夹名"
              className="rounded-xl"
            />
          </div>

          <label className="flex items-start gap-3 cursor-pointer rounded-xl bg-surface-container p-3">
            <Switch checked={makeDefault} onCheckedChange={setMakeDefault} />
            <div className="flex-1 min-w-0">
              <div className="text-sm font-medium text-on-surface">设为默认联系人</div>
              <p className="text-xs text-on-surface-variant mt-0.5">
                点击底部「聊天」标签时直接打开此联系人。
              </p>
            </div>
          </label>
        </div>

        <DialogFooter className="gap-2">
          <DialogClose asChild>
            <Button variant="ghost" className="rounded-full text-primary">
              取消
            </Button>
          </DialogClose>
          <Button
            onClick={handleSave}
            className="rounded-full bg-primary text-on-primary hover:bg-primary/90"
          >
            添加
          </Button>
        </DialogFooter>
      </DialogContent>
    </Dialog>
  );
}