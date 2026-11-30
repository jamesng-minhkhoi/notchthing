"use client";

import {
  createContext,
  useCallback,
  useContext,
  useEffect,
  useMemo,
  useRef,
  useState,
  type ReactNode,
} from "react";
import { DEMO_TRACKS, type DemoTrack } from "@/lib/constants";
import { ambientPreview } from "@/lib/audioPreview";

interface NotchContextValue {
  queue: DemoTrack[];
  currentTrack: DemoTrack;
  isPlaying: boolean;
  soundEnabled: boolean;
  isExpanded: boolean;
  isDraggingTrack: boolean;
  isDropHover: boolean;
  toastMessage: string | null;
  progress: number;
  setIsExpanded: (val: boolean) => void;
  setIsDraggingTrack: (val: boolean) => void;
  setIsDropHover: (val: boolean) => void;
  togglePlay: () => void;
  toggleSound: () => void;
  selectTrack: (track: DemoTrack, autoPlay?: boolean) => void;
  stashTrack: (track: DemoTrack) => void;
  nextTrack: () => void;
  prevTrack: () => void;
  seekTo: (fraction: number) => void;
}

const NotchContext = createContext<NotchContextValue | null>(null);

export function NotchProvider({ children }: { children: ReactNode }) {
  const [queue, setQueue] = useState<DemoTrack[]>(DEMO_TRACKS);
  const [currentId, setCurrentId] = useState<string>(DEMO_TRACKS[0].id);
  const [isPlaying, setIsPlaying] = useState<boolean>(true);
  const [soundEnabled, setSoundEnabled] = useState<boolean>(false);
  const [isExpanded, setIsExpanded] = useState<boolean>(false);
  const [isDraggingTrack, setIsDraggingTrack] = useState<boolean>(false);
  const [isDropHover, setIsDropHover] = useState<boolean>(false);
  const [toastMessage, setToastMessage] = useState<string | null>(null);
  const [progress, setProgress] = useState<number>(0.34);

  const toastTimerRef = useRef<ReturnType<typeof setTimeout> | null>(null);

  const currentTrack = useMemo(
    () => queue.find((t) => t.id === currentId) ?? queue[0] ?? DEMO_TRACKS[0],
    [queue, currentId]
  );

  const showToast = useCallback((msg: string) => {
    setToastMessage(msg);
    if (toastTimerRef.current) clearTimeout(toastTimerRef.current);
    toastTimerRef.current = setTimeout(() => setToastMessage(null), 2200);
  }, []);

  // Gentle simulated progress bar when playing
  useEffect(() => {
    if (!isPlaying) return;
    const id = setInterval(() => {
      setProgress((prev) => (prev >= 0.99 ? 0 : prev + 0.0025));
    }, 1000);
    return () => clearInterval(id);
  }, [isPlaying]);

  // Web Audio chord preview strictly when soundEnabled && isPlaying
  useEffect(() => {
    if (soundEnabled && isPlaying) {
      ambientPreview.start(currentTrack.chords);
    } else {
      ambientPreview.stop();
    }
    return () => ambientPreview.stop();
  }, [soundEnabled, isPlaying, currentTrack]);

  const togglePlay = useCallback(() => {
    setIsPlaying((prev) => !prev);
  }, []);

  const toggleSound = useCallback(() => {
    setSoundEnabled((prev) => {
      const next = !prev;
      if (next) setIsPlaying(true);
      return next;
    });
  }, []);

  const selectTrack = useCallback((track: DemoTrack, autoPlay = true) => {
    setCurrentId(track.id);
    setProgress(0.08);
    if (autoPlay) setIsPlaying(true);
  }, []);

  const stashTrack = useCallback(
    (track: DemoTrack) => {
      setQueue((prev) => {
        const exists = prev.some((t) => t.id === track.id);
        return exists ? prev : [track, ...prev];
      });
      setCurrentId(track.id);
      setProgress(0.04);
      setIsPlaying(true);
      setIsExpanded(true);
      setIsDraggingTrack(false);
      setIsDropHover(false);
      showToast(`Stashed in ${track.folder}`);
    },
    [showToast]
  );

  const nextTrack = useCallback(() => {
    const idx = queue.findIndex((t) => t.id === currentTrack.id);
    const next = queue[(idx + 1) % queue.length];
    if (next) {
      setCurrentId(next.id);
      setProgress(0.04);
      setIsPlaying(true);
    }
  }, [queue, currentTrack.id]);

  const prevTrack = useCallback(() => {
    const idx = queue.findIndex((t) => t.id === currentTrack.id);
    const prev = queue[(idx - 1 + queue.length) % queue.length];
    if (prev) {
      setCurrentId(prev.id);
      setProgress(0.04);
      setIsPlaying(true);
    }
  }, [queue, currentTrack.id]);

  const seekTo = useCallback((fraction: number) => {
    setProgress(Math.max(0, Math.min(1, fraction)));
  }, []);

  const value = useMemo<NotchContextValue>(
    () => ({
      queue,
      currentTrack,
      isPlaying,
      soundEnabled,
      isExpanded,
      isDraggingTrack,
      isDropHover,
      toastMessage,
      progress,
      setIsExpanded,
      setIsDraggingTrack,
      setIsDropHover,
      togglePlay,
      toggleSound,
      selectTrack,
      stashTrack,
      nextTrack,
      prevTrack,
      seekTo,
    }),
    [
      queue,
      currentTrack,
      isPlaying,
      soundEnabled,
      isExpanded,
      isDraggingTrack,
      isDropHover,
      toastMessage,
      progress,
      togglePlay,
      toggleSound,
      selectTrack,
      stashTrack,
      nextTrack,
      prevTrack,
      seekTo,
    ]
  );

  return <NotchContext.Provider value={value}>{children}</NotchContext.Provider>;
}

export function useNotch() {
  const ctx = useContext(NotchContext);
  if (!ctx) throw new Error("useNotch must be used inside NotchProvider");
  return ctx;
}
