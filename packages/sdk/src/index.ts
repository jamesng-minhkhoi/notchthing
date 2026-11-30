export * from "./types.js";
export { ui } from "./ui.js";
import type { NotchPluginDefinition } from "./types.js";

/**
 * Registers a declarative NotchThing plugin onto the JavaScriptCore host bridge.
 */
export function definePlugin<S extends Record<string, unknown>>(
  definition: NotchPluginDefinition<S>
): NotchPluginDefinition<S> {
  const hostGlobal = globalThis as unknown as {
    __notchthingPlugin?: NotchPluginDefinition<Record<string, unknown>>;
  };
  hostGlobal.__notchthingPlugin = definition as unknown as NotchPluginDefinition<
    Record<string, unknown>
  >;
  return definition;
}
