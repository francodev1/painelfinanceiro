import type { Config } from "tailwindcss";

const config: Config = {
  content: [
    "./pages/**/*.{js,ts,jsx,tsx,mdx}",
    "./components/**/*.{js,ts,jsx,tsx,mdx}",
    "./app/**/*.{js,ts,jsx,tsx,mdx}",
    "./lib/**/*.{js,ts,jsx,tsx,mdx}",
  ],
  theme: {
    extend: {
      colors: {
        background: "var(--background)",
        foreground: "var(--foreground)",
        ink: "#16302B",
        paper: "#F7F3EA",
        "paper-dim": "#EFE9DA",
        ok: "#4C7A5D",
        "ok-bg": "#E7EFE4",
        alert: "#C4432B",
        "alert-bg": "#F7E4DF",
        gold: "#B8862E",
        "gold-bg": "#F3E9D2",
        text: "#3A362C",
        "text-dim": "#8A8371",
        line: "#DDD4BE",
      },
      fontFamily: {
        serif: ["Georgia", "Iowan Old Style", "serif"],
        mono: ["ui-monospace", "SFMono-Regular", "Menlo", "monospace"],
      },
    },
  },
  plugins: [],
};
export default config;
