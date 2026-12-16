export type Band = {
  level: string
}

declare module 'claude-code' {
  interface PluginState {
    'benjys-ponytail': { band: Band }
  }
}
