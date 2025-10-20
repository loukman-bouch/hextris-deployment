# Unprivileged NGINX base image for security best practices
FROM nginxinc/nginx-unprivileged:1.28-alpine3.21

# Copy application files
COPY hextris/ /usr/share/nginx/html/
COPY nginx/default.conf /etc/nginx/conf.d/default.conf

# Health check for container monitoring
HEALTHCHECK --interval=30s --timeout=3s --retries=3 \
    CMD wget --no-verbose --tries=1 --spider http://localhost:8080/health || exit 1

    
EXPOSE 8080


CMD ["nginx", "-g", "daemon off;"]