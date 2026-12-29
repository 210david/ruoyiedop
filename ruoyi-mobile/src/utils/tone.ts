import type { Tone } from '@/mock/workbench'

export const tonePalette: Record<Tone, { color: string; bg: string }> = {
  primary: { color: 'var(--edop-color-primary)', bg: 'rgba(110, 159, 232, 0.14)' },
  success: { color: 'var(--edop-color-success)', bg: 'rgba(93, 187, 138, 0.14)' },
  warning: { color: 'var(--edop-color-warning)', bg: 'rgba(221, 166, 92, 0.14)' },
  danger: { color: 'var(--edop-color-danger)', bg: 'rgba(228, 131, 117, 0.14)' },
  neutral: { color: 'rgba(255, 255, 255, 0.55)', bg: 'rgba(255, 255, 255, 0.07)' }
}
