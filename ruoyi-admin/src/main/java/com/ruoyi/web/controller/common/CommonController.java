package com.ruoyi.web.controller.common;

import java.io.File;
import java.io.FileInputStream;
import java.io.IOException;
import java.io.OutputStream;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.util.ArrayList;
import java.util.List;
import com.ruoyi.common.annotation.Anonymous;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.apache.commons.io.IOUtils;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.MediaType;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.multipart.MultipartFile;
import com.ruoyi.common.annotation.RateLimiter;
import com.ruoyi.common.config.RuoYiConfig;
import com.ruoyi.common.constant.Constants;
import com.ruoyi.common.core.domain.AjaxResult;
import com.ruoyi.common.enums.LimitType;
import com.ruoyi.common.utils.StringUtils;
import com.ruoyi.common.utils.file.FileStorageUtils;
import com.ruoyi.common.utils.file.FileUploadUtils;
import com.ruoyi.common.utils.file.FileUtils;
import com.ruoyi.common.utils.file.MimeTypeUtils;
import com.ruoyi.framework.config.ServerConfig;

/**
 * 通用请求处理
 * 
 * @author ruoyi
 */
@RestController
@RequestMapping("/common")
public class CommonController
{
    private static final Logger log = LoggerFactory.getLogger(CommonController.class);

    @Autowired
    private ServerConfig serverConfig;

    private static final String FILE_DELIMITER = ",";

    /** 单文件上传上限参数键（单位 MB），由后台「参数设置」维护 */
    private static final String CONFIG_UPLOAD_MAX_MB = "system.upload.maxFileSizeMb";

    /** 默认单文件上传上限（MB），配置缺失时兜底 */
    private static final int DEFAULT_UPLOAD_MAX_MB = 50;

    @Autowired
    private com.ruoyi.system.service.ISysConfigService configService;

    /**
     * 获取单文件上传上限（MB）
     * 前端上传组件据此展示并校验，避免前端写死的数值与后端/网关限制不一致
     */
    @GetMapping("/uploadMaxSize")
    public AjaxResult uploadMaxSize()
    {
        AjaxResult ajax = AjaxResult.success();
        ajax.put("maxSizeMb", getUploadMaxMb());
        return ajax;
    }

    /** 读取单文件上传上限（MB），配置非法时回落默认值 */
    private int getUploadMaxMb()
    {
        try
        {
            String val = configService.selectConfigByKey(CONFIG_UPLOAD_MAX_MB);
            if (com.ruoyi.common.utils.StringUtils.isNotEmpty(val))
            {
                int mb = Integer.parseInt(val.trim());
                if (mb > 0)
                {
                    return mb;
                }
            }
        }
        catch (Exception e)
        {
            log.warn("读取上传大小配置失败，使用默认值 {}MB", DEFAULT_UPLOAD_MAX_MB, e);
        }
        return DEFAULT_UPLOAD_MAX_MB;
    }

    /**
     * 通用下载请求
     * 
     * @param fileName 文件名称
     * @param delete 是否删除
     */
    @GetMapping("/download")
    public void fileDownload(String fileName, Boolean delete, HttpServletResponse response, HttpServletRequest request)
    {
        try
        {
            if (!FileUtils.checkAllowDownload(fileName))
            {
                throw new Exception(StringUtils.format("文件名称({})非法，不允许下载。 ", fileName));
            }
            String realFileName = System.currentTimeMillis() + fileName.substring(fileName.indexOf("_") + 1);
            String filePath = RuoYiConfig.getDownloadPath() + fileName;

            // 安全加固：规范化路径后必须仍在下载根目录内（防目录穿越，CVE-2026-76576 同源风险）
            Path basePath = Paths.get(RuoYiConfig.getDownloadPath()).toAbsolutePath().normalize();
            Path targetPath = Paths.get(filePath).toAbsolutePath().normalize();
            if (!targetPath.startsWith(basePath))
            {
                throw new Exception(StringUtils.format("文件名称({})非法，不允许下载。 ", fileName));
            }

            response.setContentType(MediaType.APPLICATION_OCTET_STREAM_VALUE);
            FileUtils.setAttachmentResponseHeader(response, realFileName);
            FileUtils.writeBytes(filePath, response.getOutputStream());
            if (delete)
            {
                FileUtils.deleteFile(filePath);
            }
        }
        catch (Exception e)
        {
            log.error("下载文件失败", e);
        }
    }

    /**
     * 通用上传请求（单个）
     */
    @RateLimiter(time = 60, count = 100, limitType = LimitType.IP)
    @PostMapping("/upload")
    public AjaxResult uploadFile(MultipartFile file) throws Exception
    {
        try
        {
            // 上传文件路径
            String filePath = RuoYiConfig.getUploadPath();
            // 上传并返回新文件名称
            String fileName = FileUploadUtils.upload(filePath, file);
            String url = serverConfig.getUrl() + fileName;
            AjaxResult ajax = AjaxResult.success();
            ajax.put("url", url);
            ajax.put("fileName", fileName);
            ajax.put("newFileName", FileUtils.getName(fileName));
            ajax.put("originalFilename", file.getOriginalFilename());
            return ajax;
        }
        catch (Exception e)
        {
            return AjaxResult.error(e.getMessage());
        }
    }

    /**
     * 通用上传请求（多个）
     */
    @RateLimiter(time = 60, count = 100, limitType = LimitType.IP)
    @PostMapping("/uploads")
    public AjaxResult uploadFiles(List<MultipartFile> files) throws Exception
    {
        try
        {
            // 上传文件路径
            String filePath = RuoYiConfig.getUploadPath();
            List<String> urls = new ArrayList<String>();
            List<String> fileNames = new ArrayList<String>();
            List<String> newFileNames = new ArrayList<String>();
            List<String> originalFilenames = new ArrayList<String>();
            for (MultipartFile file : files)
            {
                // 上传并返回新文件名称
                String fileName = FileUploadUtils.upload(filePath, file);
                String url = serverConfig.getUrl() + fileName;
                urls.add(url);
                fileNames.add(fileName);
                newFileNames.add(FileUtils.getName(fileName));
                originalFilenames.add(file.getOriginalFilename());
            }
            AjaxResult ajax = AjaxResult.success();
            ajax.put("urls", StringUtils.join(urls, FILE_DELIMITER));
            ajax.put("fileNames", StringUtils.join(fileNames, FILE_DELIMITER));
            ajax.put("newFileNames", StringUtils.join(newFileNames, FILE_DELIMITER));
            ajax.put("originalFilenames", StringUtils.join(originalFilenames, FILE_DELIMITER));
            return ajax;
        }
        catch (Exception e)
        {
            return AjaxResult.error(e.getMessage());
        }
    }

    /**
     * 本地资源通用下载
     * 文件已加密存储，下载时需解密解压
     */
    @GetMapping("/download/resource")
    public void resourceDownload(String resource, HttpServletRequest request, HttpServletResponse response)
            throws Exception
    {
        FileInputStream fis = null;
        try
        {
            if (!FileUtils.checkAllowDownload(resource))
            {
                throw new Exception(StringUtils.format("资源文件({})非法，不允许下载。 ", resource));
            }
            // 本地资源路径
            String localPath = RuoYiConfig.getProfile();
            // 安全加固：资源路径必须以 /profile 前缀开头（防止拼接出任意路径）
            String normalizedResource = resource.startsWith("/") ? resource : "/" + resource;
            if (!normalizedResource.startsWith(Constants.RESOURCE_PREFIX))
            {
                throw new Exception(StringUtils.format("资源文件({})非法，不允许下载。 ", resource));
            }
            // 数据库资源地址
            String downloadPath = localPath + FileUtils.stripPrefix(resource);
            // 安全加固：规范化路径后必须仍在 profile 根目录内（防目录穿越，CVE-2026-76576）
            Path basePath = Paths.get(localPath).toAbsolutePath().normalize();
            Path targetPath = Paths.get(downloadPath).toAbsolutePath().normalize();
            if (!targetPath.startsWith(basePath))
            {
                throw new Exception(StringUtils.format("资源文件({})非法，不允许下载。 ", resource));
            }
            // 下载名称
            String downloadName = StringUtils.substringAfterLast(downloadPath, "/");
            response.setContentType(MediaType.APPLICATION_OCTET_STREAM_VALUE);
            FileUtils.setAttachmentResponseHeader(response, downloadName);
            // 解密解压后输出
            fis = new FileInputStream(downloadPath);
            OutputStream os = response.getOutputStream();
            FileStorageUtils.decryptStream(fis, os);
        }
        catch (Exception e)
        {
            log.error("下载文件失败", e);
        }
        finally
        {
            IOUtils.closeQuietly(fis);
        }
    }

    /**
     * 安全的文件访问接口（需登录认证）
     * 替代原先 /profile/** 静态资源直接映射，所有上传文件的访问必须经过此接口
     * 支持 /profile/upload/2024/01/01/xxx.pdf 格式的资源路径
     * 图片/PDF 返回 inline（可内联预览），其他文件返回 attachment（强制下载）
     *
     * @param resource 资源路径，如 /profile/upload/2024/01/01/xxx.pdf
     */
    @GetMapping("/file/access")
    public void fileAccess(String resource, HttpServletResponse response)
    {
        FileInputStream fis = null;
        try
        {
            // 1. 安全校验：禁止目录穿越
            if (StringUtils.isEmpty(resource) || resource.contains(".."))
            {
                response.setStatus(HttpServletResponse.SC_BAD_REQUEST);
                log.warn("非法文件访问请求: {}", resource);
                return;
            }

            // 2. 安全校验：必须以 /profile/ 开头
            String normalized = resource.startsWith("/") ? resource : "/" + resource;
            if (!normalized.startsWith("/profile/"))
            {
                response.setStatus(HttpServletResponse.SC_BAD_REQUEST);
                log.warn("非法文件访问路径(非/profile/): {}", resource);
                return;
            }

            // 3. 安全校验：提取文件扩展名并校验白名单
            String extension = StringUtils.substringAfterLast(resource, ".").toLowerCase();
            if (StringUtils.isEmpty(extension) || !isAllowedAccessExtension(extension))
            {
                response.setStatus(HttpServletResponse.SC_FORBIDDEN);
                log.warn("非法文件访问(禁止的扩展名): {}", resource);
                return;
            }

            // 4. 安全校验：构建本地文件路径，确保不会越出上传根目录
            String localPath = RuoYiConfig.getProfile();
            String relativePath = StringUtils.substringAfter(normalized, "/profile");
            Path basePath = Paths.get(localPath).toAbsolutePath().normalize();
            Path targetPath = basePath.resolve(relativePath.substring(1)).normalize();

            if (!targetPath.startsWith(basePath))
            {
                response.setStatus(HttpServletResponse.SC_FORBIDDEN);
                log.warn("非法文件访问(越出根目录): {}", resource);
                return;
            }

            File file = targetPath.toFile();
            if (!file.exists() || !file.isFile())
            {
                response.setStatus(HttpServletResponse.SC_NOT_FOUND);
                log.warn("访问的文件不存在: {}", resource);
                return;
            }

            // 5. 根据文件类型设置 Content-Type
            String contentType = getAccessContentType(extension);
            // 图片和PDF可以内联预览，其他类型强制下载
            boolean inline = isInlinePreviewExtension(extension);
            if (inline)
            {
                response.setContentType(contentType);
                response.setHeader("Content-Disposition", "inline");
            }
            else
            {
                response.setContentType(MediaType.APPLICATION_OCTET_STREAM_VALUE);
                String downloadName = file.getName();
                FileUtils.setAttachmentResponseHeader(response, downloadName);
            }
            // 注意：加密文件解压后的实际大小与磁盘文件大小不同，不设置 Content-Length
            // 认证文件内容不做浏览器缓存，避免服务端修复/文件更新后命中过期响应
            response.setHeader("Cache-Control", "no-store");

            // 6. 读取加密文件并解密解压后输出
            fis = new FileInputStream(file);
            OutputStream os = response.getOutputStream();
            FileStorageUtils.decryptStream(fis, os);
        }
        catch (Exception e)
        {
            log.error("安全文件访问失败: {}", resource, e);
        }
        finally
        {
            IOUtils.closeQuietly(fis);
        }
    }

    /**
     * Office 文档通用在线预览（服务端 LibreOffice 转 PDF，与 AI 知识问答数据来源预览同一能力）
     *
     * 规范（unified-development-standards.md「Office 文档预览规范」）：
     * - doc/docx/xls/xlsx/ppt/pptx/rtf 等禁止仅依赖前端 docx-preview 渲染，必须优先服务端转 PDF
     * - 转换结果缓存 uploadPath/convert/{md5(resource)}.pdf，源文件 mtime 变化自动失效重转
     * - 失败/不支持时返回 500 + JSON 错误体，前端按规范回退前端渲染或提示下载
     *
     * @param resource 资源路径，如 /profile/upload/2026/09/21/xxx.docx
     */
    @GetMapping("/file/preview")
    public void filePreview(String resource, HttpServletResponse response)
    {
        try
        {
            // 安全校验：与 /common/file/access 同口径（禁目录穿越、限 /profile/、扩展名白名单）
            if (StringUtils.isEmpty(resource) || resource.contains(".."))
            {
                response.setStatus(HttpServletResponse.SC_BAD_REQUEST);
                return;
            }
            String normalized = resource.startsWith("/") ? resource : "/" + resource;
            if (!normalized.startsWith("/profile/"))
            {
                response.setStatus(HttpServletResponse.SC_BAD_REQUEST);
                return;
            }
            String extension = StringUtils.substringAfterLast(normalized, ".").toLowerCase();
            if (StringUtils.isEmpty(extension) || !isAllowedAccessExtension(extension))
            {
                response.setStatus(HttpServletResponse.SC_FORBIDDEN);
                return;
            }
            if (!com.ruoyi.ai.core.OfficeConvertUtils.isConvertible(extension))
            {
                writeJsonError(response, "该格式不支持服务端转换预览");
                return;
            }

            // 定位本地文件
            String relativePath = StringUtils.substringAfter(normalized, "/profile");
            Path basePath = Paths.get(RuoYiConfig.getProfile()).toAbsolutePath().normalize();
            Path targetPath = basePath.resolve(relativePath.substring(1)).normalize();
            if (!targetPath.startsWith(basePath))
            {
                response.setStatus(HttpServletResponse.SC_FORBIDDEN);
                return;
            }
            File srcFile = targetPath.toFile();
            if (!srcFile.exists() || !srcFile.isFile())
            {
                writeJsonError(response, "原文件已丢失，请下载后查看");
                return;
            }

            // 解密解压到临时文件后转换（磁盘文件可能为加密存储）
            File decFile = File.createTempFile("edop-preview-src-", "." + extension);
            try (FileInputStream fis = new FileInputStream(srcFile))
            {
                FileStorageUtils.decryptStream(fis, java.nio.file.Files.newOutputStream(decFile.toPath()));
            }
            String cacheKey = org.springframework.util.DigestUtils.md5DigestAsHex(normalized.getBytes(java.nio.charset.StandardCharsets.UTF_8));
            File pdf = com.ruoyi.ai.core.OfficeConvertUtils.getOrCreatePdf(cacheKey, decFile);
            decFile.delete();
            if (pdf == null || !pdf.exists())
            {
                writeJsonError(response, "文档转换预览失败，请下载原文件查看");
                return;
            }

            response.setContentType(MediaType.APPLICATION_PDF_VALUE);
            response.setHeader("Content-Disposition", "inline");
            response.setHeader("Cache-Control", "no-store");
            response.setContentLengthLong(pdf.length());
            FileInputStream pis = new FileInputStream(pdf);
            OutputStream os = response.getOutputStream();
            byte[] buf = new byte[8192];
            int len;
            while ((len = pis.read(buf)) > 0)
            {
                os.write(buf, 0, len);
            }
            pis.close();
        }
        catch (Exception e)
        {
            log.error("Office 文档预览失败: {}", resource, e);
        }
    }

    /** 预览失败时输出 JSON 错误体（前端据此回退渲染方式） */
    private void writeJsonError(HttpServletResponse response, String msg)
    {
        try
        {
            response.setStatus(HttpServletResponse.SC_INTERNAL_SERVER_ERROR);
            response.setContentType("application/json;charset=UTF-8");
            response.getWriter().write("{\"msg\":\"" + msg + "\",\"code\":500}");
        }
        catch (Exception ignored)
        {
        }
    }

    /**
     * 判断文件扩展名是否允许通过 /common/file/access 访问
     * 只允许图片、文档、视频、压缩包等安全类型
     */
    private boolean isAllowedAccessExtension(String extension)
    {
        // 禁止访问的扩展名（可执行/脚本文件）
        if (MimeTypeUtils.isForbiddenExtension(extension))
        {
            return false;
        }
        // 允许访问的扩展名白名单
        String[] allowed = MimeTypeUtils.DEFAULT_ALLOWED_EXTENSION;
        for (String ext : allowed)
        {
            if (ext.equalsIgnoreCase(extension))
            {
                return true;
            }
        }
        return false;
    }

    /**
     * 判断文件是否可以内联预览（图片和PDF）
     */
    private boolean isInlinePreviewExtension(String extension)
    {
        return MimeTypeUtils.isImageExtension(extension) || "pdf".equalsIgnoreCase(extension);
    }

    /**
     * 根据扩展名获取访问的 Content-Type
     */
    private String getAccessContentType(String extension)
    {
        switch (extension.toLowerCase())
        {
            case "png":
                return "image/png";
            case "jpg":
            case "jpeg":
                return "image/jpeg";
            case "gif":
                return "image/gif";
            case "bmp":
                return "image/bmp";
            case "pdf":
                return "application/pdf";
            case "mp4":
                return "video/mp4";
            case "avi":
                return "video/x-msvideo";
            default:
                return MediaType.APPLICATION_OCTET_STREAM_VALUE;
        }
    }

    /**
     * 文件下载 Demo 页面 — 用于浏览器端直接验证 file/access 代理链路
     * 访问: http://localhost:82/common/file/demo?token=xxx
     */
    @Anonymous
    @GetMapping("/file/demo")
    public void fileDownloadDemo(String token, HttpServletResponse response) throws Exception
    {
        response.setContentType("text/html;charset=UTF-8");
        String html = "<!DOCTYPE html>\n" +
"<html><head><meta charset='utf-8'><title>Download Demo</title>\n" +
"<style>\n" +
"body{font-family:sans-serif;padding:30px;background:#f5f6f8}\n" +
"h1{color:#1f1f1f}\n" +
".card{background:#fff;border:1px solid #e4e5e9;border-radius:8px;padding:18px;margin:12px 0}\n" +
"button{padding:8px 18px;background:#1677ff;color:#fff;border:0;border-radius:6px;cursor:pointer;margin:4px 6px 4px 0;font-size:13px}\n" +
"button:hover{background:#0958d9}\n" +
"pre{background:#1f1f1f;color:#d4d4d4;padding:10px;border-radius:6px;font-size:12px;overflow:auto;max-height:180px;white-space:pre-wrap}\n" +
".ok{color:#52c41a;font-weight:bold}\n" +
".err{color:#f5222d;font-weight:bold}\n" +
".label{font-size:13px;color:#8c8f95;margin-bottom:6px}\n" +
"input{padding:6px 10px;border:1px solid #d9d9d9;border-radius:4px;width:600px;font-size:12px;font-family:monospace}\n" +
"</style></head><body>\n" +
"<h1>🔧 File Download Demo</h1>\n" +
"<p>验证 /common/file/access 代理链路 · 三种下载方式对比</p>\n" +
"<p><span class='label'>图片 resource:</span> <input id='imgRes' value='/profile/upload/2026/12/10/4c4fac4a-c6be-4845-9ffc-fbb7cf3c08f1_20261210105507A001.png'></p>\n" +
"<p><span class='label'>文档 resource:</span> <input id='docRes' value='/profile/upload/2026/12/10/系统项目会议纪要_20261210115427A001.docx'></p>\n" +
"<p><span class='label'>Token:</span> <input id='tk' value='" + (token != null ? token : "") + "'></p>\n" +
"\n<div class='card'>\n" +
"<div class='label'>方式 1: fetch + blob + a.click() (前端 MsgRender.vue 用这个)</div>\n" +
"<button onclick='testBlob(\"img\")'>⬇️ 下载图片 (fetch blob)</button>\n" +
"<button onclick='testBlob(\"doc\")'>⬇️ 下载文档 (fetch blob)</button>\n" +
"<pre id='log1'>点击按钮测试...</pre>\n" +
"</div>\n" +
"\n<div class='card'>\n" +
"<div class='label'>方式 2: 直接 open /common/file/access?resource=xxx&token=xxx</div>\n" +
"<button onclick='testOpen(\"img\")'>🖼️ 打开图片</button>\n" +
"<button onclick='testOpen(\"doc\")'>📄 打开文档</button>\n" +
"<pre id='log2'>点击测试 (后端 Content-Disposition:attachment 会直接弹下载框)</pre>\n" +
"</div>\n" +
"\n<div class='card'>\n" +
"<div class='label'>方式 3: fetch 原始 URL 看响应头</div>\n" +
"<button onclick='testHeaders()'>🔍 探测代理直链响应头</button>\n" +
"<pre id='log3'>点击看 response headers...</pre>\n" +
"</div>\n" +
"\n<script>\n" +
"function buildUrl(res){\n" +
"  var tk=document.getElementById('tk').value.trim();\n" +
"  if(!tk){alert('请先登录, 或在 /login 拿 token');return null;}\n" +
"  var p=new URLSearchParams();\n" +
"  p.set('resource',res);   // URLSearchParams.set 会自动做单次编码, 和 MsgRender.vue 完全一致\n" +
"  p.set('token',tk);\n" +
"  return '/common/file/access?'+p.toString();\n" +
"}\n" +
"\n" +
"function testBlob(kind){\n" +
"  var res=kind==='img'?document.getElementById('imgRes').value.trim():document.getElementById('docRes').value.trim();\n" +
"  var name=kind==='img'?'test.png':'test.docx';\n" +
"  var log=document.getElementById('log1');\n" +
"  var url=buildUrl(res); if(!url) return;\n" +
"  log.textContent='>>> fetch '+res+' ...';\n" +
"  console.log('FETCH URL:',location.origin+url);\n" +
"  fetch(url,{credentials:'omit'})\n" +
"    .then(function(r){\n" +
"      log.textContent+='\\nHTTP '+r.status+' '+r.statusText;\n" +
"      log.textContent+='\\nContent-Type: '+(r.headers.get('content-type')||'');\n" +
"      log.textContent+='\\nContent-Disposition: '+(r.headers.get('content-disposition')||'');\n" +
"      if(!r.ok) throw new Error('HTTP '+r.status);\n" +
"      return r.blob().then(function(b){return{b:b,s:b.size,t:b.type};});\n" +
"    })\n" +
"    .then(function(x){\n" +
"      log.textContent+='\\nblob size: '+x.s+' bytes ('+(x.s/1024).toFixed(1)+' KB)';\n" +
"      log.textContent+='\\nblob type: '+x.t;\n" +
"      var blobUrl=URL.createObjectURL(x.b);\n" +
"      var a=document.createElement('a');\n" +
"      a.href=blobUrl; a.download=name; a.style.display='none';\n" +
"      document.body.appendChild(a); a.click(); document.body.removeChild(a);\n" +
"      setTimeout(function(){URL.revokeObjectURL(blobUrl);},3000);\n" +
"      log.innerHTML+='\\n<span class=ok>✅ 已触发下载! 检查浏览器下载栏 / Downloads 文件夹</span>';\n" +
"    })\n" +
"    .catch(function(e){log.innerHTML+='\\n<span class=err>❌ FAILED: '+e.message+'</span>';console.error(e);});\n" +
"}\n" +
"\n" +
"function testOpen(kind){\n" +
"  var res=kind==='img'?document.getElementById('imgRes').value.trim():document.getElementById('docRes').value.trim();\n" +
"  var log=document.getElementById('log2');\n" +
"  var url=buildUrl(res); if(!url) return;\n" +
"  log.textContent='window.open('+location.origin+url.substring(0,60)+'...)';\n" +
"  window.open(url,'_blank');\n" +
"}\n" +
"\n" +
"function testHeaders(){\n" +
"  var res=document.getElementById('imgRes').value.trim();\n" +
"  var log=document.getElementById('log3');\n" +
"  var url=buildUrl(res); if(!url) return;\n" +
"  log.textContent='HEAD '+url.substring(0,60)+'...';\n" +
"  fetch(url,{method:'HEAD',credentials:'omit'})\n" +
"    .then(function(r){\n" +
"      var s='HTTP '+r.status+' '+r.statusText+'\\n';\n" +
"      r.headers.forEach(function(v,k){s+=k+': '+v+'\\n';});\n" +
"      log.textContent=s;\n" +
"    })\n" +
"    .catch(function(e){log.innerHTML+='<span class=err>FAILED: '+e.message+'</span>';});\n" +
"}\n" +
"</script>\n" +
"</body></html>";
        response.getWriter().write(html);
    }
}
