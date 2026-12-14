import { Config } from '@stencil/core';
import { sass } from '@stencil/sass';

export const config: Config = {
  namespace: 'moodvoice-ui',
  srcDir: './src',
  tsconfig: 'tsconfig.build.json',
  plugins: [sass()],
  outputTargets: [
    {
      type: 'dist',
      esmLoaderPath: '../loader',
    },
    {
      type: 'dist-custom-elements',
      dir: 'dist/components',
      externalRuntime: true,
      customElementsExportBehavior: 'default',
      generateTypeDeclarations: true,
    },
  ],
};
