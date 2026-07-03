"use client";

import { Contact } from "@/lib/types";

interface Props {
  contact: Pick<Contact, "emoji" | "color" | "name">;
  size?: number;
  className?: string;
}

export function ContactAvatar({ contact, size = 48, className }: Props) {
  const hue = Number(contact.color) || 150;
  return (
    <div
      className={
        "relative flex items-center justify-center rounded-full shrink-0 overflow-hidden " +
        (className ?? "")
      }
      style={{
        width: size,
        height: size,
        background: `oklch(0.82 0.09 ${hue})`,
        boxShadow: "inset 0 0 0 1px oklch(1 0 0 / 0.25)",
      }}
      aria-hidden
    >
      <span
        style={{ fontSize: Math.round(size * 0.5), lineHeight: 1 }}
        className="select-none"
      >
        {contact.emoji}
      </span>
    </div>
  );
}
