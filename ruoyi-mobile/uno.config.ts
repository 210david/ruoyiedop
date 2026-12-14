import { defineConfig, presetUno, transformerVariantGroup } from 'unocss'
import presetRemToPx from '@unocss/preset-rem-to-px'

export default defineConfig({
  presets: [
    presetUno(),
    // UnoCSS 默认输出 rem，统一转 px，再由 postcss 转 vw
    presetRemToPx()
  ],
  transformers: [transformerVariantGroup()],
  theme: {
    colors: {
      primary: '#409EFF',
      success: '#67C23A',
      warning: '#E6A23C',
      danger: '#F56C6C',
      info: '#909399'
    }
  },
  shortcuts: {
    'flex-center': 'flex items-center justify-center',
    'flex-between': 'flex items-center justify-between',
    'text-ellipsis': 'overflow-hidden whitespace-nowrap text-ellipsis'
  }
})
