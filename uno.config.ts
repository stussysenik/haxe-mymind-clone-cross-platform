import { defineConfig, presetWind3 } from 'unocss'

// The entire design system. Palette carried over from mymind-clone-web's
// design-tokens.ts (the proven warm-paper / dark-navy pairing).
export default defineConfig({
  // Sources are passed by the `css` script (@unocss/cli) rather than declared
  // here: hxx class names are plain string literals in .hx files, and the CLI
  // scans them directly into www/uno.gen.css, which main.js imports.
  presets: [presetWind3()],
  darkMode: 'class',
  theme: {
    colors: {
      bg: { DEFAULT: '#F7F6F3', dark: '#0B1020' },
      surface: { DEFAULT: '#EFEEEB', dark: '#121A2B' },
      card: { DEFAULT: '#FFFFFF', dark: '#151D31' },
      fg: { DEFAULT: '#2D2D2D', dark: '#F5EFE5' },
      muted: { DEFAULT: '#6B6B6B', dark: '#9AA5BD' },
      accent: { DEFAULT: '#FF6B4A', hover: '#E35332' },
      riso: {
        teal: '#00A99D',
        pink: '#FF48B0',
        blue: '#2B579A',
        purple: '#9D7AD2',
        yellow: '#FFE800',
      },
    },
    borderRadius: { sm: '6px', DEFAULT: '10px', lg: '14px', xl: '18px' },
    fontFamily: {
      display: '"Libre Baskerville", Georgia, serif',
      sans: 'Inter, system-ui, -apple-system, sans-serif',
    },
  },
  shortcuts: {
    // layout
    masonry: 'columns-1 sm:columns-2 lg:columns-3 xl:columns-4 gap-4',
    // surfaces
    card: 'break-inside-avoid mb-4 rounded-lg bg-card dark:bg-card-dark shadow-sm hover:shadow-md transition-shadow cursor-pointer overflow-hidden',
    'card-img': 'w-full block object-cover',
    'card-title': 'font-display text-base leading-snug text-fg dark:text-fg-dark',
    'card-body': 'font-sans text-sm leading-relaxed text-muted dark:text-muted-dark',
    // atoms
    chips: 'flex flex-wrap gap-1 mt-2',
    chip: 'px-2 py-0.5 rounded-sm text-xs font-sans bg-surface dark:bg-surface-dark text-muted dark:text-muted-dark',
    btn: 'px-4 py-2 rounded font-sans text-sm bg-surface dark:bg-surface-dark text-fg dark:text-fg-dark hover:opacity-80 transition-opacity cursor-pointer border-none',
    'btn-accent': 'btn bg-accent text-white hover:bg-accent-hover',
    input:
      'w-full px-3 py-2 rounded font-sans text-sm bg-card dark:bg-card-dark text-fg dark:text-fg-dark border border-black/10 dark:border-white/10 outline-none focus:border-accent',
    // overlays
    backdrop: 'fixed inset-0 bg-black/40 backdrop-blur-sm z-40',
    'overlay-panel':
      'fixed left-1/2 top-1/2 -translate-x-1/2 -translate-y-1/2 z-50 w-[min(92vw,44rem)] max-h-[88vh] overflow-y-auto rounded-xl bg-card dark:bg-card-dark shadow-xl',
    modal:
      'fixed left-1/2 top-1/2 -translate-x-1/2 -translate-y-1/2 z-50 w-[min(90vw,32rem)] p-6 rounded-xl bg-card dark:bg-card-dark shadow-xl',
    // states
    'empty-hero': 'flex flex-col items-center justify-center gap-3 py-24 text-center text-muted dark:text-muted-dark',
    shimmer: 'animate-pulse bg-surface dark:bg-surface-dark',
    // tachyons-flavoured spacing kept as shortcuts so the vocabulary is stable
    pa2: 'p-2',
    pa3: 'p-3',
    pa4: 'p-4',
    mt2: 'mt-2',
    mt3: 'mt-3',
    mb3: 'mb-3',
  },
})
