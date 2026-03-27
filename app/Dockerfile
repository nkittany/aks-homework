FROM node:20-alpine

WORKDIR /app

COPY package.json .
RUN npm install

COPY index.js .

# Liveness probe endpoint
RUN npm install express

EXPOSE 3000

CMD ["node", "index.js"]