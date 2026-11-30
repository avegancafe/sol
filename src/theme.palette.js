// Fork-only (avegancafe/sol): theme tokens backed by CSS variables. The
// defaults are upstream's colors, so with no `theme` in config.json the app
// renders exactly as upstream. src/theme.ts overrides them at runtime.

// Tailwind's neutral palette, as space-separated RGB.
const neutral = {
	50: "250 250 250",
	100: "245 245 245",
	200: "229 229 229",
	300: "212 212 212",
	400: "163 163 163",
	500: "115 115 115",
	600: "82 82 82",
	700: "64 64 64",
	800: "38 38 38",
	900: "23 23 23",
	950: "10 10 10",
};

const rgbVar = (name) => `rgb(var(--color-${name}) / <alpha-value>)`;

const defaults = {
	"--color-white": "255 255 255",
	"--color-black": "0 0 0",
	"--color-border-light": "rgba(0, 0, 0, .1)",
	"--color-border-dark": "rgba(255, 255, 255, .1)",
	"--color-border-window-dark": "#FFFFFF25",
	...Object.fromEntries(
		Object.entries(neutral).map(([k, v]) => [`--color-neutral-${k}`, v]),
	),
};

const colors = {
	white: rgbVar("white"),
	black: rgbVar("black"),
	neutral: Object.fromEntries(
		Object.keys(neutral).map((k) => [k, rgbVar(`neutral-${k}`)]),
	),
	lightBorder: "var(--color-border-light)",
	darkBorder: "var(--color-border-dark)",
	darkWindowEdge: "var(--color-border-window-dark)",
};

module.exports = { neutralShades: Object.keys(neutral), defaults, colors };
