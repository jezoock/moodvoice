import { defineVitestConfig } from '@stencil/vitest/config';
import { stencilVitestPlugin } from '@stencil/vitest/plugin';

export default defineVitestConfig({
  stencilConfig: './stencil.config.ts',
  plugins: [stencilVitestPlugin()],
  test: {
    globals: false,
    environment: 'stencil',
    include: ['src/**/*.spec.{ts,tsx}'],
  },
});
