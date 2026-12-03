# Build stage
FROM node:20-alpine AS builder

WORKDIR /app

COPY package*.json ./

RUN npm ci

COPY . .

RUN npm run build

# Production stage
FROM nginx:alpine

COPY --from=builder /app/dist /usr/share/nginx/html

#Create a non-root user
RUN addgroup -S appgroup && adduser -S appuser -G appgroup

#Run the application as a non-root user
USER appuser

EXPOSE 80

CMD ["nginx", "-g", "daemon off;"]
