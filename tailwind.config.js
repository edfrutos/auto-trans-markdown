// Configuración de Tailwind para la interfaz web (static/).
// Sustituye al antiguo `tailwind.config` en línea del CDN: genera
// static/vendor/tailwind.css con scripts/build-web-vendor.sh.
/** @type {import('tailwindcss').Config} */
module.exports = {
  content: ['./static/index.html', './static/js/**/*.js'],
  theme: {
    extend: {
      fontFamily: { sans: ['"Plus Jakarta Sans"', 'system-ui', 'sans-serif'] },
      colors: {
        primary: { DEFAULT: '#0D9488', dark: '#0F766E', light: '#14B8A6' },
        surface: { DEFAULT: '#F0FDFA', card: '#FFFFFF' },
        ink: { DEFAULT: '#134E4A', muted: '#475569' },
        accent: { DEFAULT: '#F97316', dark: '#EA580C' },
      },
    },
  },
};
