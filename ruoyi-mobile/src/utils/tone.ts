import type { Tone } from '@/mock/workbench'

export const tonePalette: Record<Tone, { color: string; bg: string }> = {
  primary: { color: 'var(--edop-color-primary)', bg: 'rgba(64, 158, 255, 0.14)' },
  success: { color: 'var(--edop-color-success)', bg: 'rgba(103, 194, 58, 0.14)' },
  warning: { color: 'var(--edop-color-warning)', bg: 'rgba(230, 162, 60, 0.14)' },
  danger: { color: 'var(--edop-color-danger)', bg: 'rgba(245, 108, 108, 0.14)' },
  neutral: { color: 'rgba(255, 255, 255, 0.55)', bg: 'rgba(255, 255, 255, 0.07)' }
}
