/** @type {import('tailwindcss').Config} */
module.exports = {
  content: [
    './pages/**/*.{js,ts,jsx,tsx,mdx}',
    './components/**/*.{js,ts,jsx,tsx,mdx}',
    './app/**/*.{js,ts,jsx,tsx,mdx}',
  ],
  theme: {
    extend: {
      colors: {
        // Primary Brand Colors
        primary: '#1E3A8A',
        secondary: '#2563EB',
        accent: '#3B82F6',
        'light-blue': '#DBEAFE',

        // Neutral Base
        background: '#F9FAFB',
        card: '#FFFFFF',
        border: '#E5E7EB',

        // Text Colors
        'text-primary': '#111827',
        'text-secondary': '#6B7280',
        'text-muted': '#9CA3AF',

        // Dark Mode / Dashboard Depth
        'dark-bg': '#0F172A',
        'dark-card': '#1E293B',
        'dark-border': '#334155',

        // Status Colors
        success: '#2563EB',
        warning: '#9CA3AF',
        error: '#374151',
      },
      fontFamily: {
        sans: ['Inter', 'system-ui', 'sans-serif'],
      },
    },
  },
  plugins: [],
};
