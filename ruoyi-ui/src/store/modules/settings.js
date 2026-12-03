import defaultSettings from '@/settings'
import { useDark, useToggle } from '@vueuse/core'
import { useDynamicTitle } from '@/utils/dynamicTitle'
import { handleThemeStyle } from '@/utils/theme'

const isDark = useDark()
const toggleDark = useToggle(isDark)

const { sideTheme, showSettings, navType, tagsView, tagsViewPersist, tagsIcon, tagsViewStyle, fixedHeader, sidebarLogo, dynamicTitle, footerVisible, footerContent } = defaultSettings

let storageSetting = ''
try { storageSetting = JSON.parse(localStorage.getItem('layout-setting')) || '' } catch (e) { storageSetting = '' }

// 滇味鲜品牌主题迁移：老用户 localStorage 里残留的若依蓝主题统一切到品牌酱红
const BRAND_THEME = '#A62B23'
const LEGACY_THEMES = ['#409EFF', '#409eff']
if (storageSetting && LEGACY_THEMES.includes(storageSetting.theme)) {
  storageSetting.theme = BRAND_THEME
  try { localStorage.setItem('layout-setting', JSON.stringify(storageSetting)) } catch (e) {}
}

const useSettingsStore = defineStore(
  'settings',
  {
    state: () => ({
      title: '',
      theme: storageSetting.theme || BRAND_THEME,
      sideTheme: storageSetting.sideTheme || sideTheme,
      showSettings: showSettings,
      navType: storageSetting.navType === undefined ? navType : storageSetting.navType,
      tagsView: storageSetting.tagsView === undefined ? tagsView : storageSetting.tagsView,
      tagsViewPersist: storageSetting.tagsViewPersist === undefined ? tagsViewPersist : storageSetting.tagsViewPersist,
      tagsIcon: storageSetting.tagsIcon === undefined ? tagsIcon : storageSetting.tagsIcon,
      tagsViewStyle: storageSetting.tagsViewStyle === undefined ? tagsViewStyle : storageSetting.tagsViewStyle,
      fixedHeader: storageSetting.fixedHeader === undefined ? fixedHeader : storageSetting.fixedHeader,
      sidebarLogo: storageSetting.sidebarLogo === undefined ? sidebarLogo : storageSetting.sidebarLogo,
      dynamicTitle: storageSetting.dynamicTitle === undefined ? dynamicTitle : storageSetting.dynamicTitle,
      footerVisible: storageSetting.footerVisible === undefined ? footerVisible : storageSetting.footerVisible,
      footerContent: footerContent,
      isDark: isDark.value,
      // 首页配置（系统名称/Logo，从后端参数加载）
      homeConfig: {
        systemName: '',
        logo: ''
      }
    }),
    actions: {
      // 修改布局设置
      changeSetting(data) {
        const { key, value } = data
        if (this.hasOwnProperty(key)) {
          this[key] = value
        }
      },
      // 设置网页标题
      setTitle(title) {
        this.title = title
        useDynamicTitle()
      },
      // 切换暗黑模式
      toggleTheme() {
        this.isDark = !this.isDark
        toggleDark()
        nextTick(() => {
          handleThemeStyle(this.theme)
        })
      },
      // 加载首页配置（系统名称/Logo），失败静默不影响使用
      loadHomeConfig() {
        import('@/api/system/homeConfig').then(({ getHomeConfig }) => getHomeConfig()).then(data => {
          this.homeConfig.systemName = data.systemName || ''
          this.homeConfig.logo = data.logo || ''
          if (this.homeConfig.systemName) {
            this.setTitle(this.homeConfig.systemName)
            document.title = this.homeConfig.systemName
          }
        }).catch(() => {})
      }
    }
  })

export default useSettingsStore
