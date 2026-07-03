"use client";

// Native (Capacitor / Android) file helpers.
// On Android there is no FS Access API, so we write each contact's notes into
// a dedicated subfolder under the app's public Documents directory:
//   Documents/<sanitized-contact-name>/<filename>.md
// This satisfies "每个联系人对应一个本地文件地址" and the files are visible to
// Obsidian / other apps via the Documents folder.

import { sanitizeFilename } from "./fileSystem";

export interface NativeDirRef {
  __native: true;
  contactId: string;
  contactName: string;
  path: string; // relative path under Documents, e.g. "读书笔记"
  label: string; // display label, e.g. "文档/读书笔记"
}

export function isNativeDirRef(h: unknown): h is NativeDirRef {
  return (
    typeof h === "object" &&
    h !== null &&
    (h as NativeDirRef).__native === true
  );
}

export function isNativePlatform(): boolean {
  if (typeof window === "undefined") return false;
  try {
    const m = window as unknown as {
      Capacitor?: { isNativePlatform?: () => boolean };
    };
    return !!m.Capacitor?.isNativePlatform?.();
  } catch {
    return false;
  }
}

export function makeNativeDirRef(
  contactId: string,
  contactName: string
): NativeDirRef {
  const path = sanitizeFilename(contactName) || "notes";
  return {
    __native: true,
    contactId,
    contactName,
    path,
    label: `文档/${path}`,
  };
}

// "Bind" a folder on native: there is no picker, we just use the contact's
// Documents subfolder. Returns a NativeDirRef synchronously.
export function pickDirectoryNative(
  contactId: string,
  contactName: string
): NativeDirRef {
  return makeNativeDirRef(contactId, contactName);
}

export async function saveMdToNativeDir(
  ref: NativeDirRef,
  filename: string,
  content: string
): Promise<void> {
  const { Filesystem, Directory, Encoding } = await import(
    "@capacitor/filesystem"
  );
  await Filesystem.writeFile({
    path: `${ref.path}/${filename}`,
    data: content,
    directory: Directory.Documents,
    recursive: true,
    encoding: Encoding.UTF8,
  });
}

export async function nativeDirExists(
  contactId: string,
  contactName: string
): Promise<boolean> {
  try {
    const { Filesystem, Directory } = await import("@capacitor/filesystem");
    const ref = makeNativeDirRef(contactId, contactName);
    await Filesystem.stat({
      path: ref.path,
      directory: Directory.Documents,
    });
    return true;
  } catch {
    return false;
  }
}
