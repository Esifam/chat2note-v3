"use client";

import { idbGet, idbPut, idbDelete, STORES } from "./idb";
import {
  isNativePlatform,
  isNativeDirRef,
  makeNativeDirRef,
  saveMdToNativeDir,
  type NativeDirRef,
} from "./native-fs";

// File System Access API helpers for writing Markdown notes to a local folder.
// On native (Capacitor/Android) we transparently use the Documents subfolder
// instead, via native-fs.ts.

type DirHandle = FileSystemDirectoryHandle;

export function fsSupported(): boolean {
  return typeof window !== "undefined" && "showDirectoryPicker" in window;
}

// Are we inside a cross-origin iframe? The File System Access picker is
// blocked in that context, so we surface a clear, actionable error.
export function inCrossOriginIframe(): boolean {
  if (typeof window === "undefined") return false;
  if (window.self === window.top) return false; // not in an iframe
  try {
    // same-origin iframe → parent accessible
    void window.parent.location.origin;
    return false;
  } catch {
    return true;
  }
}

export class FolderPickerError extends Error {}

export async function pickDirectory(): Promise<DirHandle | null> {
  if (!fsSupported()) {
    throw new FolderPickerError(
      "当前浏览器不支持文件夹选择。请用 Chrome / Edge 桌面浏览器，或编译为 Android App 使用。"
    );
  }
  if (inCrossOriginIframe()) {
    throw new FolderPickerError(
      "当前在嵌入预览窗口中，浏览器禁止选择文件夹。请点击预览右上角『Open in New Tab / 在新标签页打开』，在独立窗口中重试。"
    );
  }
  try {
    const handle = await (window as unknown as {
      showDirectoryPicker: (opts?: {
        mode?: "read" | "readwrite";
      }) => Promise<DirHandle>;
    }).showDirectoryPicker({ mode: "readwrite" });
    return handle;
  } catch (e) {
    if (e instanceof DOMException && (e.name === "AbortError" || e.name === "NotAllowedError")) {
      // user cancelled
      return null;
    }
    // SecurityError etc.
    throw new FolderPickerError(
      "选择文件夹失败：" +
        (e instanceof Error ? e.message : String(e)) +
        "。请在独立窗口中打开本应用后重试。"
    );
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
  handle: DirHandle | NativeDirRef,
  filename: string,
  content: string
): Promise<void> {
  if (isNativeDirRef(handle)) {
    await saveMdToNativeDir(handle, filename, content);
    return;
  }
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

export async function saveImageToDir(
  handle: DirHandle | NativeDirRef,
  filename: string,
  dataUrl: string
): Promise<void> {
  if (isNativeDirRef(handle)) {
    const base64 = dataUrl.substring(dataUrl.indexOf(",") + 1);
    const { Filesystem, Directory, Encoding } = await import(
      "@capacitor/filesystem"
    );
    await Filesystem.writeFile({
      path: `${handle.path}/${filename}`,
      data: base64,
      directory: Directory.Documents,
      recursive: true,
      encoding: Encoding.UTF8,
    });
    return;
  }
  const ok = await verifyPermission(handle, true);
  if (!ok) throw new Error("没有文件夹写入权限");
  const blob = dataUrlToBlob(dataUrl);
  const fileHandle = await handle.getFileHandle(filename, { create: true });
  const writable = await (
    fileHandle as unknown as {
      createWritable: () => Promise<{
        write: (data: Blob) => Promise<void>;
        close: () => Promise<void>;
      }>;
    }
  ).createWritable();
  await writable.write(blob);
  await writable.close();
}

function dataUrlToBlob(dataUrl: string): Blob {
  const [meta, b64] = dataUrl.split(",");
  const mime = /data:(.*?);base64/.exec(meta)?.[1] ?? "application/octet-stream";
  const bin = atob(b64);
  const len = bin.length;
  const arr = new Uint8Array(len);
  for (let i = 0; i < len; i++) arr[i] = bin.charCodeAt(i);
  return new Blob([arr], { type: mime });
}

export function extFromDataUrl(dataUrl: string): string {
  const mime = /data:(.*?);/.exec(dataUrl)?.[1] ?? "image/png";
  if (mime.includes("png")) return ".png";
  if (mime.includes("jpeg") || mime.includes("jpg")) return ".jpg";
  if (mime.includes("webp")) return ".webp";
  if (mime.includes("gif")) return ".gif";
  if (mime.includes("bmp")) return ".bmp";
  return ".png";
}

export function buildImageFilename(contactName: string, createdAt: number, ext: string): string {
  const d = new Date(createdAt);
  const pad = (n: number) => String(n).padStart(2, "0");
  const stamp = `${d.getFullYear()}${pad(d.getMonth() + 1)}${pad(d.getDate())}-${pad(d.getHours())}${pad(d.getMinutes())}${pad(d.getSeconds())}`;
  return `${sanitizeFilename(contactName)}-${stamp}-img${ext}`;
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
// On native, the "handle" is a NativeDirRef reconstructed from the contact.
export type StoredDirHandle = DirHandle | NativeDirRef;

export async function getDirHandle(
  contactId: string,
  contactName?: string
): Promise<StoredDirHandle | null> {
  if (isNativePlatform() && contactName) {
    return makeNativeDirRef(contactId, contactName);
  }
  const h = await idbGet<StoredDirHandle>(STORES.dirHandles, contactId);
  return h ?? null;
}

export async function setDirHandle(
  contactId: string,
  handle: StoredDirHandle
): Promise<void> {
  if (isNativeDirRef(handle)) return; // native: nothing to persist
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
