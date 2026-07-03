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
import { Folder, FolderCheck, Sparkles } from "lucide-react";
import { useMoji } from "@/lib/store";
import { AVATAR_EMOJIS } from "@/lib/types";
import { fsSupported } from "@/lib/fileSystem";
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
  const [pickFolder, setPickFolder] = useState(true);
  const [makeDefault, setMakeDefault] = useState(false);

  const reset = () => {
    setName("");
    setEmoji(AVATAR_EMOJIS[0]);
    setFileAddress("");
    setPickFolder(true);
    setMakeDefault(false);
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
        pickFolder,
        makeDefault,
      });
      toast({
        title: "已添加地址",
        description: c.hasDirHandle
          ? `已绑定文件夹：${c.fileAddress}`
          : "未绑定文件夹，将使用下载方式保存",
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

          <div className="space-y-1.5">
            <Label htmlFor="file-addr">文件地址（可选标签）</Label>
            <Input
              id="file-addr"
              value={fileAddress}
              onChange={(e) => setFileAddress(e.target.value)}
              placeholder="仅作显示标签，如：读书笔记"
              className="rounded-xl"
            />
          </div>

          <div className="rounded-xl bg-surface-container p-3 space-y-3">
            <label className="flex items-start gap-3 cursor-pointer">
              <Switch
                checked={pickFolder}
                onCheckedChange={setPickFolder}
                disabled={!fsSupported()}
              />
              <div className="flex-1 min-w-0">
                <div className="flex items-center gap-1.5 text-sm font-medium text-on-surface">
                  {pickFolder ? (
                    <FolderCheck className="h-4 w-4 text-primary" />
                  ) : (
                    <Folder className="h-4 w-4 text-on-surface-variant" />
                  )}
                  绑定本地文件夹
                </div>
                <p className="text-xs text-on-surface-variant mt-0.5">
                  {fsSupported()
                    ? "保存时将 Markdown 笔记写入你选择的文件夹（适合 Obsidian 库）。"
                    : "当前浏览器不支持文件夹选择，将使用下载方式保存。"}
                </p>
              </div>
            </label>

            <label className="flex items-start gap-3 cursor-pointer">
              <Switch checked={makeDefault} onCheckedChange={setMakeDefault} />
              <div className="flex-1 min-w-0">
                <div className="text-sm font-medium text-on-surface">设为默认联系人</div>
                <p className="text-xs text-on-surface-variant mt-0.5">
                  点击底部「聊天」标签时直接打开此联系人。
                </p>
              </div>
            </label>
          </div>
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
