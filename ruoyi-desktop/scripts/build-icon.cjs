// 把 build/icon-*.png 合并成 icon.ico (Windows 安装包图标)
const fs = require('fs');
const path = require('path');

const buildDir = path.join(__dirname, '..', 'build');

// 收集所有 icon-*.png (按尺寸从小到大)
const entries = fs.readdirSync(buildDir)
  .filter(f => /^icon-\d+\.png$/.test(f))
  .map(f => ({
    file: f,
    size: parseInt(f.match(/\d+/)[0]),
    buf: fs.readFileSync(path.join(buildDir, f))
  }))
  .sort((a, b) => a.size - b.size);

console.log(`收集到 ${entries.length} 个 PNG:`);
entries.forEach(e => console.log(`  ${e.file}  ${e.buf.length} bytes`));

// 计算每个 entry 的 offset
const headerSize = 6;
const dirEntrySize = 16;
const pngOffsets = [];
let curOffset = headerSize + dirEntrySize * entries.length;
entries.forEach(e => { pngOffsets.push(curOffset); curOffset += e.buf.length; });

// ======= ICO Header (6 bytes) =======
const header = Buffer.alloc(6);
header.writeUInt16LE(0, 0);          // Reserved
header.writeUInt16LE(1, 2);          // Type = ICO
header.writeUInt16LE(entries.length, 4);  // Count

// ======= Directory Entries (16 bytes each) =======
const dirEntries = entries.map((e, i) => {
  const buf = Buffer.alloc(16)
  // ICO 格式: 0 表示 256, 所以 >=256 的尺寸存 0
  buf.writeUInt8(e.size >= 256 ? 0 : e.size, 0)
  buf.writeUInt8(e.size >= 256 ? 0 : e.size, 1)
  buf.writeUInt8(0, 2); buf.writeUInt8(0, 3)
  buf.writeUInt16LE(1, 4)
  buf.writeUInt16LE(32, 6)
  buf.writeUInt32LE(e.buf.length, 8)
  buf.writeUInt32LE(pngOffsets[i], 12)
  return buf
})

// ======= 拼接 =======
const parts = [header, ...dirEntries, ...entries.map(e => e.buf)];
const ico = Buffer.concat(parts);
const outPath = path.join(buildDir, 'icon.ico');
fs.writeFileSync(outPath, ico);
console.log(`\n✅ 生成 icon.ico: ${ico.length} bytes → ${outPath}`);

// 同时把最大那张 PNG 复制成 icon.png (备用)
const largest = entries[entries.length - 1];
fs.copyFileSync(path.join(buildDir, largest.file), path.join(buildDir, 'icon.png'));
console.log(`✅ 备用 icon.png: ${largest.file}`);
