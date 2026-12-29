FROM node:24-alpine AS dependencies
WORKDIR /app
COPY services/order-service/package*.json ./
RUN npm ci --omit=dev --ignore-scripts --no-audit --no-fund

FROM node:24-alpine
RUN apk upgrade --no-cache && rm -rf /usr/local/lib/node_modules/npm /usr/local/bin/npm /usr/local/bin/npx
WORKDIR /app
ENV NODE_ENV=production PORT=3003
COPY --from=dependencies /app/node_modules ./node_modules
COPY scripts/config.cjs ./
COPY services/order-service/src ./src
USER 1000:1000
EXPOSE 3003
CMD ["node", "--require", "./config.cjs", "src/index.js"]
