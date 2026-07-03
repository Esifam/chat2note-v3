"use client";

import { ChevronLeft } from "lucide-react";
import { ReactNode } from "react";
import { cn } from "@/lib/utils";

interface Props {
  title: string;
  subtitle?: string;
  onBack?: () => void;
  leading?: ReactNode;
  actions?: ReactNode;
  className?: string;
}

export function TopAppBar({ title, subtitle, onBack, leading, actions, className }: Props) {
  return (
    <header
      className={cn(
        "shrink-0 z-20 bg-surface-container/95 backdrop-blur border-b border-outline-variant/40",
        className
      )}
    >
      <div className="h-16 px-2 flex items-center gap-1">
        {leading ??
          (onBack ? (
            <button
              type="button"
              onClick={onBack}
              aria-label="返回"
              className="state-layer h-10 w-10 rounded-full flex items-center justify-center text-on-surface"
            >
              <ChevronLeft className="h-6 w-6" />
            </button>
          ) : null)}
        <div className="flex-1 min-w-0 px-2">
          <h1 className="text-lg font-semibold truncate text-on-surface leading-tight">
            {title}
          </h1>
          {subtitle && (
            <p className="text-xs text-on-surface-variant truncate leading-tight">
              {subtitle}
            </p>
          )}
        </div>
        {actions && <div className="flex items-center gap-1 pr-1">{actions}</div>}
      </div>
    </header>
  );
}
