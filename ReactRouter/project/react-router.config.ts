import type { Config } from "@react-router/dev/config";

export default {
  // Server-side render by default, to enable SPA mode set this to `false`
  ssr: true,
  // Forms of the address in the browser (.env) are also accepted behind a server that offers it with HTTPS. Read by the
  // build
  allowedActionOrigins: process.env.ORIGIN
    ? [new URL(process.env.ORIGIN).host]
    : [],
} satisfies Config;
