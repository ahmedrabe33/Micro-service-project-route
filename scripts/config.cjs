// Preload only in containers. Mounted files take precedence over ambient values.
const fs = require('node:fs');
const env = process.env;
function read(key) {
  const value = fs.readFileSync('/run/secrets/' + key, 'utf8').trim();
  if (!value) throw Error('Empty ' + key);
  return value;
}
for (const key of ['JWT_SECRET', 'INTERNAL_TOKEN', 'ADMIN_PASSWORD']) {
  if (fs.existsSync('/run/secrets/' + key)) env[key] = read(key);
}
env.REDIS_URL = 'redis://:' + encodeURIComponent(read('REDIS_PASSWORD')) + '@redis:6379';
if (env.DB_NAME) {
  const base = 'postgres://app:' + encodeURIComponent(read('POSTGRES_PASSWORD')) + '@postgres:5432';
  env.DATABASE_BASE_URL = base;
  env.DATABASE_URL = base + '/' + env.DB_NAME;
}
