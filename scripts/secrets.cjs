const fs = require('node:fs');
const { randomBytes } = require('node:crypto');
const dir = require('node:path').join(__dirname, '../.secrets');
fs.mkdirSync(dir, { recursive: true, mode: 0o700 });
if (process.platform !== 'win32') fs.chmodSync(dir, 0o700);
for (const key of ['POSTGRES_PASSWORD','REDIS_PASSWORD','JWT_SECRET','INTERNAL_TOKEN','ADMIN_PASSWORD']) {
  const file = dir + '/' + key;
  if (!fs.existsSync(file)) fs.writeFileSync(file, randomBytes(32).toString('hex'), {flag:'wx', mode:0o600});
  // Compose bind mounts retain host permissions across different container UIDs.
  if (process.platform !== 'win32') fs.chmodSync(file, 0o444);
  if (!/^[a-f0-9]{64}$/.test(fs.readFileSync(file,'utf8'))) throw Error('Invalid secret file ' + key);
}
