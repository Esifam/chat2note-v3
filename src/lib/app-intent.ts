"use client";

import { isNativePlatform } from "./native-fs";

export interface LaunchIntent {
  text: string | null;
  image: { dataUrl: string; filename: string; mimeType?: string } | null;
  error?: string;
}

interface AppIntentPlugin {
  getLaunchIntent(): Promise<LaunchIntent>;
}

let plugin: AppIntentPlugin | null = null;

function getPlugin(): AppIntentPlugin | null {
  if (!isNativePlatform()) return null;
  if (typeof window === "undefined") return null;
  if (plugin) return plugin;
  try {
    const w = window as unknown as {
      Capacitor?: {
        Plugins?: { AppIntent?: AppIntentPlugin };
        registerPlugin?: (name: string) => AppIntentPlugin;
      };
    };
    if (w.Capacitor?.Plugins?.AppIntent) {
      plugin = w.Capacitor.Plugins.AppIntent;
    } else if (w.Capacitor?.registerPlugin) {
      plugin = w.Capacitor.registerPlugin("AppIntent");
    }
  } catch {
    plugin = null;
  }
  return plugin;
}

export async function getLaunchIntent(): Promise<LaunchIntent | null> {
  const p = getPlugin();
  if (!p) return null;
  try {
    return await p.getLaunchIntent();
  } catch (e) {
    console.warn("AppIntent.getLaunchIntent failed", e);
    return null;
  }
}
