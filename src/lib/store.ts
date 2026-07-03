"use client";

import { create } from "zustand";
import { v4 as uuid } from "uuid";
import {
  Contact,
  Message,
  MessageSearchHit,
  Settings,
  TabKey,
  DEFAULT_SETTINGS,
  AVATAR_EMOJIS,
  AVATAR_HUES,
} from "./types";
import { applyThemeColor } from "./theme";
import {
  idbGetAll,
  idbPut,
  idbDelete,
  idbGetByIndex,
  idbGet,
  STORES,
} from "./idb";
import {
  buildMdFilename,
  downloadMd,
  getDirHandle,
  pickDirectory,
  removeDirHandle,
  saveImageToDir,
  saveMdToDir,
  setDirHandle,
} from "./fileSystem";
import { isNativePlatform } from "./native-fs";
import { callOpenAIClient } from "./clientChat";

const SETTINGS_KEY = "app-settings";

async function persistContact(c: Contact) {
  await idbPut(STORES.contacts, c);
}
async function persistMessage(m: Message) {
  await idbPut(STORES.messages, m);
}
async function deleteMessageId(id: string) {
  await idbDelete(STORES.messages, id);
}

interface ChatRequestMessage {
  role: "user" | "assistant";
  content: string;
}

interface MojiState {
  hydrated: boolean;
  activeTab: TabKey;
  activeContactId: string | null;
  searchQuery: string;

  contacts: Contact[];
  messagesByContact: Record<string, Message[]>;
  settings: Settings;

  sending: boolean;

  hydrate: () => Promise<void>;
  loadMessages: (contactId: string) => Promise<void>;

  setActiveTab: (t: TabKey) => void;
  setSearchQuery: (q: string) => void;
  openContact: (id: string) => void;
  openDefaultChat: () => void;

  addContact: (input: {
    name: string;
    emoji: string;
    fileAddress: string;
    dirHandle: FileSystemDirectoryHandle | null;
    makeDefault: boolean;
  }) => Promise<Contact>;
  deleteContact: (id: string) => Promise<void>;
  setDefaultContact: (id: string) => Promise<void>;
  rebindFolder: (id: string) => Promise<boolean>;
  bindFolderForActive: () => Promise<boolean>;

  sendMessage: (text: string, image?: { dataUrl: string; filename: string } | null) => Promise<void>;
  retryMessage: (messageId: string) => Promise<void>;
  deleteMessagePair: (messageId: string) => Promise<void>;
  clearChat: (contactId: string) => Promise<void>;
  reSaveMd: (messageId: string) => Promise<void>;

  pendingShare: { text?: string; imageDataUrl?: string } | null;
  consumePendingShare: () => void;
  checkShareIntent: () => Promise<void>;

  searchMessages: (query: string) => Promise<MessageSearchHit[]>;

  saveSettings: (s: Partial<Settings>) => Promise<void>;
  applyTheme: () => void;
}

export const useMoji = create<MojiState>((set, get) => ({
  hydrated: false,
  activeTab: "address",
  activeContactId: null,
  searchQuery: "",
  contacts: [],
  messagesByContact: {},
  settings: DEFAULT_SETTINGS,
  sending: false,
  pendingShare: null,

  hydrate: async () => {
    if (get().hydrated) return;
    try {
      const [contacts, settingsRaw] = await Promise.all([
        idbGetAll<Contact>(STORES.contacts),
        idbGet<Settings>(STORES.settings, SETTINGS_KEY),
      ]);
      let settings = settingsRaw ?? DEFAULT_SETTINGS;
      // On native, force-off the built-in model (no server available).
      if (isNativePlatform() && settings.useBuiltIn) {
        settings = { ...settings, useBuiltIn: false };
        await idbPut(STORES.settings, settings, SETTINGS_KEY);
      }

      let list = contacts.sort((a, b) => b.createdAt - a.createdAt);
      if (list.length > 0 && !list.some((c) => c.isDefault)) {
        list = list.map((c, i) => (i === 0 ? { ...c, isDefault: true } : c));
        await persistContact(list[0]);
      }

      set({
        contacts: list,
        settings,
        activeContactId: list.find((c) => c.isDefault)?.id ?? list[0]?.id ?? null,
        hydrated: true,
      });
      get().applyTheme();

      // On native, check for a shared payload (image/text) from the launch intent.
      void get().checkShareIntent();
    } catch (e) {
      console.error("hydrate failed", e);
      set({ hydrated: true });
      get().applyTheme();
    }
  },

  checkShareIntent: async () => {
    if (!isNativePlatform()) return;
    const { getLaunchIntent } = await import("./app-intent");
    const intent = await getLaunchIntent();
    if (!intent) return;
    if (!intent.text && !intent.image) return;
    // Open default contact's chat.
    const def = get().contacts.find((c) => c.isDefault) ?? get().contacts[0];
    if (def) {
      set({ activeContactId: def.id, activeTab: "chat" });
      void get().loadMessages(def.id);
    }
    set({
      pendingShare: {
        text: intent.text ?? undefined,
        imageDataUrl: intent.image?.dataUrl,
      },
    });
  },

  loadMessages: async (contactId) => {
    try {
      const msgs = await idbGetByIndex<Message>(STORES.messages, "contactId", contactId);
      msgs.sort((a, b) => a.createdAt - b.createdAt);
      set({
        messagesByContact: {
          ...get().messagesByContact,
          [contactId]: msgs,
        },
      });
    } catch (e) {
      console.error("loadMessages failed", e);
    }
  },

  setActiveTab: (t) => set({ activeTab: t }),
  setSearchQuery: (q) => set({ searchQuery: q }),

  openContact: (id) => {
    set({ activeContactId: id, activeTab: "chat", searchQuery: "" });
    void get().loadMessages(id);
  },

  openDefaultChat: () => {
    const def = get().contacts.find((c) => c.isDefault) ?? get().contacts[0];
    if (def) {
      set({ activeContactId: def.id, activeTab: "chat" });
      void get().loadMessages(def.id);
    } else {
      set({ activeTab: "chat" });
    }
  },

  addContact: async (input) => {
    const id = uuid();
    let hasDirHandle = false;
    let fileAddress = input.fileAddress?.trim() || input.name.trim();

    if (isNativePlatform()) {
      // Native: every contact auto-binds to Documents/<name>
      hasDirHandle = true;
      fileAddress = `文档/${input.name.trim()}`;
    } else if (input.dirHandle) {
      await setDirHandle(id, input.dirHandle);
      hasDirHandle = true;
      fileAddress = input.dirHandle.name || fileAddress;
    }

    const contacts = get().contacts;
    const isFirst = contacts.length === 0;
    const isDefault = input.makeDefault || isFirst;

    const contact: Contact = {
      id,
      name: input.name.trim(),
      emoji:
        input.emoji || AVATAR_EMOJIS[Math.floor(Math.random() * AVATAR_EMOJIS.length)],
      color: String(AVATAR_HUES[Math.floor(Math.random() * AVATAR_HUES.length)]),
      fileAddress,
      hasDirHandle,
      isDefault,
      createdAt: Date.now(),
      messageCount: 0,
    };

    await persistContact(contact);

    let nextContacts = [...contacts, contact];
    if (isDefault) {
      for (const c of contacts) {
        if (c.isDefault && c.id !== id) {
          const updated = { ...c, isDefault: false };
          await persistContact(updated);
        }
      }
      nextContacts = nextContacts.map((c) => ({ ...c, isDefault: c.id === id }));
    }
    set({ contacts: nextContacts });
    return contact;
  },

  deleteContact: async (id) => {
    const msgs = get().messagesByContact[id] ?? [];
    for (const m of msgs) await deleteMessageId(m.id);
    await idbDelete(STORES.contacts, id);
    await removeDirHandle(id);

    let next = get().contacts.filter((c) => c.id !== id);
    if (!next.some((c) => c.isDefault) && next.length > 0) {
      next = next.map((c, i) => (i === 0 ? { ...c, isDefault: true } : c));
      await persistContact(next[0]);
    }
    const nextMsgs = { ...get().messagesByContact };
    delete nextMsgs[id];
    set({
      contacts: next,
      messagesByContact: nextMsgs,
      activeContactId:
        get().activeContactId === id
          ? next.find((c) => c.isDefault)?.id ?? next[0]?.id ?? null
          : get().activeContactId,
    });
  },

  setDefaultContact: async (id) => {
    const contacts = get().contacts;
    const next = contacts.map((c) => ({ ...c, isDefault: c.id === id }));
    for (const c of next) await persistContact(c);
    set({ contacts: next });
  },

  rebindFolder: async (id) => {
    if (isNativePlatform()) {
      const next = get().contacts.map((x) =>
        x.id === id
          ? { ...x, hasDirHandle: true, fileAddress: `文档/${x.name}` }
          : x
      );
      const updated = next.find((x) => x.id === id);
      if (updated) await persistContact(updated);
      set({ contacts: next });
      return true;
    }
    const handle = await pickDirectory();
    if (!handle) return false; // user cancelled
    await setDirHandle(id, handle);
    const next = get().contacts.map((c) =>
      c.id === id
        ? { ...c, hasDirHandle: true, fileAddress: handle.name || c.fileAddress }
        : c
    );
    const updated = next.find((c) => c.id === id);
    if (updated) await persistContact(updated);
    set({ contacts: next });
    return true;
  },
  bindFolderForActive: async () => {
    const id = get().activeContactId;
    if (!id) return false;
    return get().rebindFolder(id);
  },

  sendMessage: async (text, image) => {
    const trimmed = text.trim();
    if (!trimmed && !image) return;
    const contactId = get().activeContactId;
    if (!contactId) return;
    const contact = get().contacts.find((c) => c.id === contactId);
    if (!contact) return;
    if (get().sending) return;

    // Save the image (if any) to the contact's folder.
    let imagePath: string | undefined;
    let imagePreview: string | undefined;
    if (image) {
      try {
        const handle = await getDirHandle(contactId, contact.name);
        if (handle) {
          await saveImageToDir(handle, image.filename, image.dataUrl);
          imagePath = image.filename;
          imagePreview = image.dataUrl;
        }
      } catch (e) {
        console.warn("save image failed", e);
      }
    }

    const userMsg: Message = {
      id: uuid(),
      contactId,
      role: "user",
      content: trimmed,
      status: "done",
      createdAt: Date.now(),
      imagePath,
      imagePreview,
    };
    const aiMsg: Message = {
      id: uuid(),
      contactId,
      role: "assistant",
      content: "",
      status: "sending",
      createdAt: Date.now() + 1,
    };

    const prev = get().messagesByContact[contactId] ?? [];
    set({
      messagesByContact: {
        ...get().messagesByContact,
        [contactId]: [...prev, userMsg, aiMsg],
      },
      sending: true,
    });
    await persistMessage(userMsg);
    await persistMessage(aiMsg);

    const history: ChatRequestMessage[] = [...prev]
      .filter((m) => m.role === "user" || (m.role === "assistant" && m.content))
      .slice(-10)
      .map((m) => ({ role: m.role, content: m.content }));

    await runCompletion(
      get,
      set,
      contact,
      userMsg,
      aiMsg,
      history,
      trimmed,
      image ? { dataUrl: image.dataUrl, filename: image.filename } : null
    );
  },

  consumePendingShare: () => set({ pendingShare: null }),

  retryMessage: async (messageId) => {
    const contactId = get().activeContactId;
    if (!contactId) return;
    const contact = get().contacts.find((c) => c.id === contactId);
    if (!contact) return;
    const msgs = get().messagesByContact[contactId] ?? [];
    const idx = msgs.findIndex((m) => m.id === messageId);
    if (idx === -1) return;
    const aiMsg = msgs[idx];
    let userMsg: Message | undefined;
    for (let i = idx - 1; i >= 0; i--) {
      if (msgs[i].role === "user") {
        userMsg = msgs[i];
        break;
      }
    }
    if (!userMsg) return;
    if (get().sending) return;

    const history: ChatRequestMessage[] = msgs
      .slice(0, idx)
      .filter((m) => m.role === "user" || (m.role === "assistant" && m.content))
      .slice(-10)
      .map((m) => ({ role: m.role, content: m.content }));

    set({
      messagesByContact: {
        ...get().messagesByContact,
        [contactId]: msgs.map((m) =>
          m.id === aiMsg.id ? { ...m, status: "sending", content: "", error: undefined } : m
        ),
      },
      sending: true,
    });
    await persistMessage({ ...aiMsg, status: "sending", content: "", error: undefined });
    const retryImage =
      userMsg.imagePreview && userMsg.imagePath
        ? { dataUrl: userMsg.imagePreview, filename: userMsg.imagePath }
        : null;
    await runCompletion(get, set, contact, userMsg, aiMsg, history, userMsg.content, retryImage);
  },

  deleteMessagePair: async (messageId) => {
    const contactId = get().activeContactId;
    if (!contactId) return;
    const msgs = get().messagesByContact[contactId] ?? [];
    const idx = msgs.findIndex((m) => m.id === messageId);
    if (idx === -1) return;

    // Determine the ids to delete: the given message (assistant or user) and
    // its paired counterpart (the immediately adjacent user/assistant message).
    const target = msgs[idx];
    const idsToDelete = new Set<string>([target.id]);
    if (target.role === "assistant") {
      // find the preceding user message
      for (let i = idx - 1; i >= 0; i--) {
        if (msgs[i].role === "user") {
          idsToDelete.add(msgs[i].id);
          break;
        }
      }
    } else {
      // user message: find the following assistant message
      for (let i = idx + 1; i < msgs.length; i++) {
        if (msgs[i].role === "assistant") {
          idsToDelete.add(msgs[i].id);
          break;
        }
      }
    }

    for (const id of idsToDelete) await deleteMessageId(id);
    const next = msgs.filter((m) => !idsToDelete.has(m.id));
    set({
      messagesByContact: {
        ...get().messagesByContact,
        [contactId]: next,
      },
    });

    // refresh contact last-message summary
    const last = next[next.length - 1];
    const nextContacts = get().contacts.map((c) =>
      c.id === contactId
        ? {
            ...c,
            lastMessage: last
              ? last.role === "assistant"
                ? "已生成笔记 · " + (last.fileName ?? "")
                : last.content.slice(0, 40)
              : undefined,
            lastMessageAt: last?.createdAt,
            messageCount: next.filter((m) => m.role === "assistant").length,
          }
        : c
    );
    const updated = nextContacts.find((c) => c.id === contactId);
    if (updated) await persistContact(updated);
    set({ contacts: nextContacts });
  },

  clearChat: async (contactId) => {
    const msgs = get().messagesByContact[contactId] ?? [];
    for (const m of msgs) await deleteMessageId(m.id);
    const nextContacts = get().contacts.map((c) =>
      c.id === contactId
        ? { ...c, lastMessage: undefined, lastMessageAt: undefined, messageCount: 0 }
        : c
    );
    const c = nextContacts.find((c) => c.id === contactId);
    if (c) await persistContact(c);
    set({
      messagesByContact: { ...get().messagesByContact, [contactId]: [] },
      contacts: nextContacts,
    });
  },

  reSaveMd: async (messageId) => {
    const contactId = get().activeContactId;
    if (!contactId) return;
    const contact = get().contacts.find((c) => c.id === contactId);
    if (!contact) return;
    const msgs = get().messagesByContact[contactId] ?? [];
    const msg = msgs.find((m) => m.id === messageId);
    if (!msg || msg.role !== "assistant" || !msg.content) return;
    const filename = msg.fileName || buildMdFilename(contact.name, msg.createdAt);
    await trySaveMd(contact, filename, msg.content, set, get, msg);
  },

  saveSettings: async (s) => {
    const next = { ...get().settings, ...s };
    await idbPut(STORES.settings, next, SETTINGS_KEY);
    set({ settings: next });
    get().applyTheme();
  },

  searchMessages: async (query) => {
    const q = query.trim().toLowerCase();
    if (!q) return [];
    const all = await idbGetAll<Message>(STORES.messages);
    const contacts = get().contacts;
    const hits: MessageSearchHit[] = [];
    for (const m of all) {
      if (!m.content) continue;
      const idx = m.content.toLowerCase().indexOf(q);
      if (idx === -1) continue;
      const contact = contacts.find((c) => c.id === m.contactId);
      if (!contact) continue;
      const start = Math.max(0, idx - 30);
      const end = Math.min(m.content.length, idx + q.length + 40);
      let snippet = m.content.slice(start, end).replace(/\s+/g, " ").trim();
      if (start > 0) snippet = "…" + snippet;
      if (end < m.content.length) snippet = snippet + "…";
      hits.push({ message: m, contact, snippet });
    }
    hits.sort((a, b) => b.message.createdAt - a.message.createdAt);
    return hits;
  },

  applyTheme: () => {
    if (typeof document === "undefined") return;
    const { theme, themeHue } = get().settings;
    const root = document.documentElement;
    const sysDark =
      typeof window !== "undefined" &&
      window.matchMedia &&
      window.matchMedia("(prefers-color-scheme: dark)").matches;
    const dark = theme === "dark" || (theme === "system" && sysDark);
    root.classList.toggle("dark", dark);
    applyThemeColor(themeHue ?? 150, dark);
  },
}));

// --- completion + save helpers ---

async function runCompletion(
  get: () => MojiState,
  set: (partial: Partial<MojiState>) => void,
  contact: Contact,
  userMsg: Message,
  aiMsg: Message,
  history: ChatRequestMessage[],
  currentText: string,
  image: { dataUrl: string; filename: string } | null
) {
  const settings = get().settings;
  const cid = contact.id;

  const patchAi = (patch: Partial<Message>) => {
    set({
      messagesByContact: {
        ...get().messagesByContact,
        [cid]: (get().messagesByContact[cid] ?? []).map((m) =>
          m.id === aiMsg.id ? { ...m, ...patch } : m
        ),
      },
    });
  };

  try {
    let content: string;
    const native = isNativePlatform();
    if (native) {
      // Native app has no server; call the OpenAI-compatible API directly.
      if (settings.useBuiltIn || !settings.apiKey) {
        throw new Error(
          "App 内无法使用内置模型。请在「设置」中关闭『使用内置模型』，并填写自定义 API Key / Base URL / 模型。"
        );
      }
      content = await callOpenAIClient({
        systemPrompt: settings.systemPrompt,
        message: currentText,
        history,
        apiKey: settings.apiKey,
        baseUrl: settings.baseUrl,
        model: settings.model,
        temperature: settings.temperature,
        maxTokens: settings.maxTokens,
        image,
      });
    } else {
      const res = await fetch("/api/chat", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({
          message: currentText,
          history,
          systemPrompt: settings.systemPrompt,
          useBuiltIn: settings.useBuiltIn,
          apiKey: settings.apiKey,
          baseUrl: settings.baseUrl,
          model: settings.model,
          maxTokens: settings.maxTokens,
          temperature: settings.temperature,
          contactName: contact.name,
          image,
        }),
      });
      if (!res.ok) {
        const errText = await res.text().catch(() => "");
        throw new Error(errText || `请求失败 (${res.status})`);
      }
      const data = (await res.json()) as { content?: string; error?: string };
      if (data.error) throw new Error(data.error);
      content = (data.content ?? "").trim();
    }
    content = (content ?? "").trim();
    if (!content) throw new Error("AI 返回为空");

    const filename = buildMdFilename(contact.name, aiMsg.createdAt);
    const updatedAi: Message = {
      ...aiMsg,
      content,
      status: "done",
      fileName: filename,
      saved: false,
      error: undefined,
    };
    patchAi({ content, status: "done", fileName: filename, saved: false, error: undefined });
    await persistMessage(updatedAi);

    await trySaveMd(contact, filename, content, set, get, updatedAi);

    const updatedContact: Contact = {
      ...contact,
      lastMessage: "已生成笔记 · " + filename,
      lastMessageAt: Date.now(),
      messageCount: (contact.messageCount ?? 0) + 1,
    };
    await persistContact(updatedContact);
    set({ contacts: get().contacts.map((c) => (c.id === contact.id ? updatedContact : c)) });
  } catch (e) {
    const err = e instanceof Error ? e.message : String(e);
    const updatedAi: Message = { ...aiMsg, status: "error", error: err };
    patchAi({ status: "error", error: err });
    await persistMessage(updatedAi);
  } finally {
    set({ sending: false });
  }
}

async function trySaveMd(
  contact: Contact,
  filename: string,
  content: string,
  set: (partial: Partial<MojiState>) => void,
  get: () => MojiState,
  msg: Message
) {
  const cid = contact.id;
  let saved = false;
  try {
    const handle = await getDirHandle(cid, contact.name);
    if (handle) {
      await saveMdToDir(handle, filename, content);
      saved = true;
    } else {
      downloadMd(filename, content);
      saved = true;
    }
  } catch (e) {
    console.warn("save md failed", e);
    saved = false;
  }

  const updated: Message = { ...msg, saved };
  await persistMessage(updated);
  set({
    messagesByContact: {
      ...get().messagesByContact,
      [cid]: (get().messagesByContact[cid] ?? []).map((m) =>
        m.id === msg.id ? updated : m
      ),
    },
  });
}
