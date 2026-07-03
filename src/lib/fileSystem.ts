"use client";

import { idbGet, idbPut, idbDelete, STORES } from "./idb";

// File System Access API helpers for writing Markdown notes to a local folder.

type DirHandle = FileSystemDirectoryHandle;

export function fsSupported(): boolean {
  return typeof window !== "undefined" && "showDirectoryPicker" in window;
}

export async function pickDirectory(): Promise<DirHandle | null> {
  if (!fsSupported()) return null;
  try {
    const handle = await (window as unknown as {
      showDirectoryPicker: (opts?: {
        mode?: "read" | "readwrite";
      }) => Promise<DirHandle>;
    }).showDirectoryPicker({ mode: "readwrite" });
    return handle;
  } catch (e) {
    // user cancelled
    return null;
  }
}

export async function verifyPermission(
  handle: DirHandle,
  readWrite = true
): Promise<boolean> {
  const opts: { mode?: "read" | "readwrite" } = {};
  if (readWrite) opts.mode = "readwrite";
  const h = handle as unknown as {
    queryPermission?: (opts: { mode?: string }) => Promise<PermissionState>;
    requestPermission?: (opts: { mode?: string }) => Promise<PermissionState>;
  };
  if (!h.queryPermission || !h.requestPermission) return true;
  if ((await h.queryPermission(opts)) === "granted") return true;
  if ((await h.requestPermission(opts)) === "granted") return true;
  return false;
}

export async function saveMdToDir(
  handle: DirHandle,
  filename: string,
  content: string
): Promise<void> {
  const ok = await verifyPermission(handle, true);
  if (!ok) throw new Error("没有文件夹写入权限");
  const fileHandle = await handle.getFileHandle(filename, { create: true });
  const writable = await (
    fileHandle as unknown as {
      createWritable: () => Promise<{
        write: (data: string) => Promise<void>;
        close: () => Promise<void>;
      }>;
    }
  ).createWritable();
  await writable.write(content);
  await writable.close();
}

// Download fallback for browsers without FS Access API.
export function downloadMd(filename: string, content: string): void {
  const blob = new Blob([content], { type: "text/markdown;charset=utf-8" });
  const url = URL.createObjectURL(blob);
  const a = document.createElement("a");
  a.href = url;
  a.download = filename;
  document.body.appendChild(a);
  a.click();
  document.body.removeChild(a);
  setTimeout(() => URL.revokeObjectURL(url), 1000);
}

// --- Dir handle persistence in IndexedDB ---
export async function getDirHandle(contactId: string): Promise<DirHandle | null> {
  const h = await idbGet<DirHandle>(STORES.dirHandles, contactId);
  return h ?? null;
}

export async function setDirHandle(contactId: string, handle: DirHandle): Promise<void> {
  await idbPut(STORES.dirHandles, handle as unknown as object, contactId);
}

export async function removeDirHandle(contactId: string): Promise<void> {
  await idbDelete(STORES.dirHandles, contactId);
}

export function sanitizeFilename(name: string): string {
  const cleaned = name.replace(/[\\/:*?"<>|]/g, "_").trim();
  return cleaned || "note";
}

export function buildMdFilename(contactName: string, createdAt: number): string {
  const d = new Date(createdAt);
  const pad = (n: number) => String(n).padStart(2, "0");
  const stamp = `${d.getFullYear()}${pad(d.getMonth() + 1)}${pad(d.getDate())}-${pad(
    d.getHours()
  )}${pad(d.getMinutes())}${pad(d.getSeconds())}`;
  return `${sanitizeFilename(contactName)}-${stamp}.md`;
}
