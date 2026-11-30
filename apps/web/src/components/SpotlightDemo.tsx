"use client";

import { useEffect, useMemo, useRef, useState } from "react";
import Image from "next/image";
import { motion, useReducedMotion } from "motion/react";
import { ArrowDown, ArrowUp, GripVertical, Play, Search } from "lucide-react";
import { DEMO_TRACKS, type DemoTrack } from "@/lib/constants";
import { useNotch } from "./NotchContext";

const FOLDERS = ["All", "Inbox", "Focus", "Chill"] as const;
type FolderFilter = (typeof FOLDERS)[number];

export function SpotlightDemo() {
  const [tracks, setTracks] = useState<DemoTrack[]>(DEMO_TRACKS);
  const [query, setQuery] = useState("");
  const [folder, setFolder] = useState<FolderFilter>("All");
  const [draggedId, setDraggedId] = useState<string | null>(null);

  const prefersReducedMotion = useReducedMotion();
  const { currentTrack, selectTrack, setIsExpanded } = useNotch();
  const searchInputRef = useRef<HTMLInputElement | null>(null);
  const containerRef = useRef<HTMLDivElement | null>(null);

  // Real ⌘K / Ctrl+K shortcut scrolls smoothly to Spotlight demo and focuses search
  useEffect(() => {
    const onKeyDown = (e: KeyboardEvent) => {
      if ((e.metaKey || e.ctrlKey) && e.key.toLowerCase() === "k") {
        e.preventDefault();
        containerRef.current?.scrollIntoView({ behavior: "smooth", block: "center" });
        setTimeout(() => searchInputRef.current?.focus(), 220);
      }
    };
    window.addEventListener("keydown", onKeyDown);
    return () => window.removeEventListener("keydown", onKeyDown);
  }, []);

  const visibleTracks = useMemo(() => {
    const q = query.trim().toLowerCase();
    return tracks.filter((t) => {
      const folderMatch = folder === "All" || t.folder === folder;
      const queryMatch =
        !q ||
        t.title.toLowerCase().includes(q) ||
        t.artist.toLowerCase().includes(q) ||
        t.tags.some((tag) => tag.includes(q));
      return folderMatch && queryMatch;
    });
  }, [tracks, query, folder]);

  const moveTrack = (fromId: string, toId: string) => {
    if (fromId === toId) return;
    setTracks((prev) => {
      const fromIdx = prev.findIndex((t) => t.id === fromId);
      const toIdx = prev.findIndex((t) => t.id === toId);
      if (fromIdx === -1 || toIdx === -1) return prev;
      const copy = [...prev];
      const [moved] = copy.splice(fromIdx, 1);
      copy.splice(toIdx, 0, moved);
      return copy;
    });
  };

  const nudgeTrack = (id: string, delta: -1 | 1) => {
    setTracks((prev) => {
      const idx = prev.findIndex((t) => t.id === id);
      const target = idx + delta;
      if (idx === -1 || target < 0 || target >= prev.length) return prev;
      const copy = [...prev];
      const [moved] = copy.splice(idx, 1);
      copy.splice(target, 0, moved);
      return copy;
    });
  };

  return (
    <div
      id="spotlight-demo"
      ref={containerRef}
      className="relative overflow-hidden rounded-[26px] p-5 shadow-[0_24px_60px_rgba(0,0,0,0.16)] ring-1 ring-black/[0.08] sm:p-7"
    >
      {/* Real Twilight Alpine Lake Wallpaper Backdrop */}
      <Image
        src="/images/twilight-wallpaper.jpg"
        alt="Twilight mountain lake macOS wallpaper"
        fill
        sizes="(max-width: 1040px) 100vw, 620px"
        className="object-cover"
      />

      {/* Floating Translucent macOS Spotlight Window */}
      <div className="relative z-10 rounded-[18px] bg-[#0b0b0f]/82 p-4 text-[#ededef] shadow-[0_24px_56px_rgba(0,0,0,0.45)] backdrop-blur-2xl ring-1 ring-white/15">
        {/* Search Bar */}
        <div className="flex items-center gap-2 rounded-[10px] border border-white/10 bg-white/[0.07] px-3 py-2">
          <Search className="h-3.5 w-3.5 shrink-0 text-white/60" strokeWidth={1.75} />
          <input
            ref={searchInputRef}
            type="text"
            value={query}
            onChange={(e) => setQuery(e.target.value)}
            placeholder="Search tracks, artists, tags..."
            aria-label="Search demo Spotlight library"
            className="w-full bg-transparent text-[12.5px] text-white placeholder-white/45 outline-none"
          />
          <span className="font-mono-tabular shrink-0 rounded-[5px] border border-white/12 bg-white/10 px-1.5 py-0.5 text-[10px] text-white/85">
            ⌘K
          </span>
        </div>

        {/* Folder Tabs with sliding pill */}
        <div className="mt-3 flex items-center gap-1 rounded-[10px] bg-white/[0.06] p-1">
          {FOLDERS.map((tab) => {
            const active = folder === tab;
            return (
              <button
                key={tab}
                type="button"
                onClick={() => setFolder(tab)}
                className={`relative flex-1 rounded-[7px] py-1 text-[11.5px] font-medium transition-colors ${
                  active ? "text-white" : "text-white/55 hover:text-white/85"
                }`}
              >
                {active && (
                  <motion.span
                    layoutId="spotlight-folder-pill"
                    transition={
                      prefersReducedMotion
                        ? { duration: 0.1 }
                        : { type: "spring", stiffness: 360, damping: 28 }
                    }
                    className="absolute inset-0 rounded-[7px] bg-white/[0.16]"
                  />
                )}
                <span className="relative z-10">{tab}</span>
              </button>
            );
          })}
        </div>

        {/* Draggable Queue List */}
        <div className="mt-3 space-y-1.5">
          {visibleTracks.length === 0 ? (
            <p className="py-8 text-center text-[12px] text-white/50">
              No tracks match &ldquo;{query}&rdquo;
            </p>
          ) : (
            visibleTracks.map((track, index) => {
              const isCurrent = currentTrack.id === track.id;
              return (
                <motion.div
                  key={track.id}
                  layout={!prefersReducedMotion}
                  draggable
                  onDragStart={() => setDraggedId(track.id)}
                  onDragOver={(e) => {
                    e.preventDefault();
                    if (draggedId && draggedId !== track.id) {
                      moveTrack(draggedId, track.id);
                    }
                  }}
                  onDragEnd={() => setDraggedId(null)}
                  className={`group flex items-center gap-2.5 rounded-[10px] border px-2.5 py-2 transition-colors ${
                    draggedId === track.id
                      ? "border-white/30 bg-white/[0.16] opacity-85"
                      : isCurrent
                        ? "border-white/18 bg-white/[0.12]"
                        : "border-transparent bg-white/[0.04] hover:bg-white/[0.09]"
                  }`}
                >
                  <GripVertical
                    className="h-3.5 w-3.5 shrink-0 cursor-grab text-white/35 group-hover:text-white/75"
                    strokeWidth={1.75}
                  />

                  <button
                    type="button"
                    onClick={() => {
                      selectTrack(track, true);
                      setIsExpanded(true);
                    }}
                    className="flex min-w-0 flex-1 items-center gap-2.5 text-left"
                  >
                    <div className="relative h-8 w-8 shrink-0 overflow-hidden rounded-[6px] ring-1 ring-white/15">
                      <Image
                        src={track.cover}
                        alt={track.title}
                        fill
                        sizes="32px"
                        className="object-cover"
                      />
                      <span className="absolute inset-0 flex items-center justify-center bg-black/35 opacity-0 transition-opacity group-hover:opacity-100">
                        <Play className="h-3 w-3 fill-white text-white" />
                      </span>
                    </div>

                    <div className="min-w-0 flex-1">
                      <p className="truncate text-[12px] font-medium text-white">{track.title}</p>
                      <p className="truncate text-[10.5px] text-white/60">
                        {track.artist} · {track.folder}
                      </p>
                    </div>
                  </button>

                  <div className="flex items-center gap-0.5 opacity-60 transition-opacity group-hover:opacity-100">
                    <button
                      type="button"
                      disabled={index === 0}
                      onClick={() => nudgeTrack(track.id, -1)}
                      aria-label={`Move ${track.title} up`}
                      className="rounded p-1 text-white/75 hover:bg-white/15 hover:text-white disabled:opacity-25"
                    >
                      <ArrowUp className="h-3 w-3" />
                    </button>
                    <button
                      type="button"
                      disabled={index === visibleTracks.length - 1}
                      onClick={() => nudgeTrack(track.id, 1)}
                      aria-label={`Move ${track.title} down`}
                      className="rounded p-1 text-white/75 hover:bg-white/15 hover:text-white disabled:opacity-25"
                    >
                      <ArrowDown className="h-3 w-3" />
                    </button>
                  </div>
                </motion.div>
              );
            })
          )}
        </div>
      </div>
    </div>
  );
}
