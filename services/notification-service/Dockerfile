FROM node:24-alpine AS dependencies
WORKDIR /app
COPY services/notification-service/package*.json ./
RUN npm ci --omit=dev --ignore-scripts --no-audit --no-fund

FROM node:24-alpine
RUN apk upgrade --no-cache && rm -rf /usr/local/lib/node_modules/npm /usr/local/bin/npm /usr/local/bin/npx
WORKDIR /app
ENV NODE_ENV=production PORT=3004
COPY --from=dependencies /app/node_modules ./node_modules
COPY scripts/config.cjs ./
COPY services/notification-service/src ./src
USER 1000:1000
EXPOSE 3004
CMD ["node", "--require", "./config.cjs", "src/index.js"]
