// In development every file with components asks for these values. This version sets them at the end of the page, sometimes
// after the application was started already, so the client imports this file before all others
if (import.meta.env.DEV && !('$RefreshReg$' in window)) {
  Object.assign(window, {
    $RefreshReg$: () => {},
    $RefreshSig$: () => (type: unknown) => type,
    __vite_plugin_react_preamble_installed__: true,
  })
}
