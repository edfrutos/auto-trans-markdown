// Configuración de Tailwind para la interfaz web (static/).
// Sustituye al antiguo `tailwind.config` en línea del CDN: genera
// static/vendor/tailwind.css con scripts/build-web-vendor.sh.
/** @type {import('tailwindcss').Config} */
module.exports = {
  // El botón de tema pone o quita la clase `dark` en <html>.
  darkMode: 'class',
  content: ['./static/index.html', './static/js/**/*.js'],
  theme: {
    extend: {
      fontFamily: { sans: ['"Plus Jakarta Sans"', 'system-ui', 'sans-serif'] },
      colors: {
        primary: { DEFAULT: '#0D9488', dark: '#0F766E', light: '#14B8A6' },
        surface: { DEFAULT: 'rgb(var(--rgb-surface) / <alpha-value>)', card: 'rgb(var(--rgb-card) / <alpha-value>)' },
        ink: { DEFAULT: 'rgb(var(--rgb-ink) / <alpha-value>)', muted: 'rgb(var(--rgb-ink-muted) / <alpha-value>)' },
        accent: { DEFAULT: '#F97316', dark: '#EA580C' },
      },
    },
  },
};
