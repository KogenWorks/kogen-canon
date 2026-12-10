1. Create `<name>.html` importing the shared CSS entry.
2. Add it to `build.rollupOptions.input` in `vite.config.js` with `fileURLToPath`.
3. Link with absolute paths: `/<name>.html`.
4. Build once, open `public/<name>.html`, confirm it is styled and linked.
