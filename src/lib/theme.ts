"use client";

export interface ThemePreset {
  name: string;
  hue: number;
  swatch: string;
}

export const THEME_PRESETS: ThemePreset[] = [
  { name: "微信绿", hue: 150, swatch: "#1f7a47" },
  { name: "琥珀橙", hue: 70, swatch: "#b8862b" },
  { name: "珊瑚红", hue: 25, swatch: "#c0432a" },
  { name: "玫瑰粉", hue: 350, swatch: "#c2185b" },
  { name: "葡萄紫", hue: 300, swatch: "#8e24aa" },
  { name: "海洋青", hue: 200, swatch: "#0277bd" },
  { name: "森林墨", hue: 170, swatch: "#00796b" },
];

// Convert a hex color (#rrggbb) to an oklch hue (0-360).
export function hexToHue(hex: string): number {
  const m = hex.replace("#", "");
  if (m.length !== 6) return 150;
  const r = parseInt(m.slice(0, 2), 16) / 255;
  const g = parseInt(m.slice(2, 4), 16) / 255;
  const b = parseInt(m.slice(4, 6), 16) / 255;
  const max = Math.max(r, g, b);
  const min = Math.min(r, g, b);
  const d = max - min;
  let h = 0;
  if (d === 0) h = 0;
  else if (max === r) h = ((g - b) / d) % 6;
  else if (max === g) h = (b - r) / d + 2;
  else h = (r - g) / d + 4;
  h = Math.round(h * 60);
  if (h < 0) h += 360;
  return h;
}

export function hueToHex(hue: number): string {
  // simple HSL → hex with fixed S/L for swatch preview
  const s = 0.55;
  const l = 0.45;
  const a = s * Math.min(l, 1 - l);
  const f = (n: number) => {
    const k = (n + hue / 30) % 12;
    const c = l - a * Math.max(-1, Math.min(k - 3, 9 - k, 1));
    return Math.round(255 * c)
      .toString(16)
      .padStart(2, "0");
  };
  return `#${f(0)}${f(8)}${f(4)}`;
}

// Apply a full M3 tonal palette derived from a single hue to :root.
export function applyThemeColor(hue: number, dark: boolean) {
  if (typeof document === "undefined") return;
  const root = document.documentElement;
  const h = String(Math.round(hue));
  const vars: Record<string, string> = dark
    ? {
        "--primary": `oklch(0.78 0.12 ${h})`,
        "--on-primary": `oklch(0.18 0.05 ${h})`,
        "--primary-foreground": `oklch(0.18 0.05 ${h})`,
        "--primary-container": `oklch(0.34 0.07 ${h})`,
        "--on-primary-container": `oklch(0.9 0.07 ${h})`,
        "--secondary": `oklch(0.62 0.03 ${h})`,
        "--secondary-foreground": `oklch(0.96 0.006 ${h})`,
        "--on-secondary": `oklch(0.22 0.02 ${h})`,
        "--secondary-container": `oklch(0.34 0.03 ${h})`,
        "--on-secondary-container": `oklch(0.9 0.02 ${h})`,
        "--ring": `oklch(0.78 0.12 ${h})`,
        "--sidebar-primary": `oklch(0.78 0.12 ${h})`,
        "--sidebar-primary-foreground": `oklch(0.18 0.05 ${h})`,
        "--background": `oklch(0.16 0.012 ${h})`,
        "--foreground": `oklch(0.96 0.006 ${h})`,
        "--surface": `oklch(0.16 0.012 ${h})`,
        "--surface-dim": `oklch(0.16 0.012 ${h})`,
        "--surface-bright": `oklch(0.23 0.015 ${h})`,
        "--surface-container-lowest": `oklch(0.11 0.012 ${h})`,
        "--surface-container-low": `oklch(0.19 0.013 ${h})`,
        "--surface-container": `oklch(0.22 0.014 ${h})`,
        "--surface-container-high": `oklch(0.26 0.015 ${h})`,
        "--surface-container-highest": `oklch(0.30 0.016 ${h})`,
        "--on-surface": `oklch(0.96 0.006 ${h})`,
        "--on-surface-variant": `oklch(0.78 0.018 ${h})`,
        "--card": `oklch(0.21 0.015 ${h})`,
        "--card-foreground": `oklch(0.96 0.006 ${h})`,
        "--popover": `oklch(0.21 0.015 ${h})`,
        "--popover-foreground": `oklch(0.96 0.006 ${h})`,
        "--muted": `oklch(0.26 0.015 ${h})`,
        "--muted-foreground": `oklch(0.72 0.02 ${h})`,
        "--accent": `oklch(0.3 0.02 ${h})`,
        "--accent-foreground": `oklch(0.92 0.01 ${h})`,
        "--outline": `oklch(0.62 0.018 ${h})`,
        "--outline-variant": `oklch(0.36 0.015 ${h})`,
        "--border": `oklch(0.36 0.015 ${h})`,
        "--input": `oklch(0.36 0.015 ${h})`,
        "--sidebar": `oklch(0.19 0.013 ${h})`,
        "--sidebar-foreground": `oklch(0.96 0.006 ${h})`,
        "--sidebar-accent": `oklch(0.3 0.02 ${h})`,
        "--sidebar-accent-foreground": `oklch(0.92 0.01 ${h})`,
        "--sidebar-border": `oklch(0.36 0.015 ${h})`,
        "--sidebar-ring": `oklch(0.78 0.12 ${h})`,
        "--inverse-primary": `oklch(0.52 0.13 ${h})`,
        "--inverse-surface": `oklch(0.92 0.006 ${h})`,
        "--inverse-on-surface": `oklch(0.22 0.015 ${h})`,
      }
    : {
        "--primary": `oklch(0.52 0.13 ${h})`,
        "--on-primary": `oklch(0.985 0.02 ${h})`,
        "--primary-foreground": `oklch(0.985 0.02 ${h})`,
        "--primary-container": `oklch(0.86 0.09 ${h})`,
        "--on-primary-container": `oklch(0.18 0.05 ${h})`,
        "--secondary": `oklch(0.72 0.03 ${h})`,
        "--secondary-foreground": `oklch(0.205 0.02 ${h})`,
        "--on-secondary": `oklch(0.205 0.02 ${h})`,
        "--secondary-container": `oklch(0.91 0.02 ${h})`,
        "--on-secondary-container": `oklch(0.24 0.02 ${h})`,
        "--ring": `oklch(0.52 0.13 ${h})`,
        "--sidebar-primary": `oklch(0.52 0.13 ${h})`,
        "--sidebar-primary-foreground": `oklch(0.985 0.02 ${h})`,
        "--background": `oklch(0.985 0.005 ${h})`,
        "--foreground": `oklch(0.205 0.02 ${h})`,
        "--surface": `oklch(0.985 0.005 ${h})`,
        "--surface-dim": `oklch(0.92 0.006 ${h})`,
        "--surface-bright": `oklch(0.99 0.004 ${h})`,
        "--surface-container-lowest": `oklch(1 0 0)`,
        "--surface-container-low": `oklch(0.97 0.005 ${h})`,
        "--surface-container": `oklch(0.95 0.006 ${h})`,
        "--surface-container-high": `oklch(0.925 0.006 ${h})`,
        "--surface-container-highest": `oklch(0.90 0.007 ${h})`,
        "--on-surface": `oklch(0.205 0.02 ${h})`,
        "--on-surface-variant": `oklch(0.42 0.025 ${h})`,
        "--card": `oklch(1 0 0)`,
        "--card-foreground": `oklch(0.205 0.02 ${h})`,
        "--popover": `oklch(0.99 0.004 ${h})`,
        "--popover-foreground": `oklch(0.205 0.02 ${h})`,
        "--muted": `oklch(0.93 0.006 ${h})`,
        "--muted-foreground": `oklch(0.45 0.02 ${h})`,
        "--accent": `oklch(0.91 0.02 ${h})`,
        "--accent-foreground": `oklch(0.24 0.02 ${h})`,
        "--outline": `oklch(0.58 0.025 ${h})`,
        "--outline-variant": `oklch(0.84 0.012 ${h})`,
        "--border": `oklch(0.88 0.01 ${h})`,
        "--input": `oklch(0.88 0.01 ${h})`,
        "--sidebar": `oklch(0.97 0.005 ${h})`,
        "--sidebar-foreground": `oklch(0.205 0.02 ${h})`,
        "--sidebar-accent": `oklch(0.91 0.02 ${h})`,
        "--sidebar-accent-foreground": `oklch(0.24 0.02 ${h})`,
        "--sidebar-border": `oklch(0.88 0.01 ${h})`,
        "--sidebar-ring": `oklch(0.52 0.13 ${h})`,
        "--inverse-primary": `oklch(0.78 0.11 ${h})`,
        "--inverse-surface": `oklch(0.24 0.02 ${h})`,
        "--inverse-on-surface": `oklch(0.95 0.006 ${h})`,
      };
  for (const [k, v] of Object.entries(vars)) root.style.setProperty(k, v);
}
