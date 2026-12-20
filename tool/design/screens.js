// Which canvas boards are app screens (shared by the render and coverage tools).
const fs = require('fs');
const path = require('path');

function appScreens(baselineDir) {
  const canvas = JSON.parse(fs.readFileSync(path.join(baselineDir, 'canvas.json')));
  return Object.entries(canvas.boards)
    .filter(([, b]) => !b.page && b.w === 390)
    .filter(([, b]) => !/アーカイブ|保留/.test(b.title || ''))
    .map(([file, b]) => ({
      name: file.replace('.dc.html', ''),
      file,
      title: b.title || '',
      w: b.w,
      h: b.h,
      gender: /^F[A-Z]/.test(file) ? 'female' : 'shared',
    }));
}

module.exports = { appScreens };
