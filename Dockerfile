FROM node:22-alpine
WORKDIR /app
COPY --chown=node:node package.json server.js ./
COPY --chown=node:node src/ ./src/
COPY --chown=node:node public/ ./public/
ARG APP_VERSION=local
ENV APP_VERSION=$APP_VERSION PORT=8080 NODE_ENV=production
USER node
EXPOSE 8080
HEALTHCHECK --interval=30s --timeout=3s CMD node -e "fetch('http://127.0.0.1:8080/api/healthz').then(r=>{if(!r.ok)process.exit(1)}).catch(()=>process.exit(1))"
CMD ["node", "server.js"]
