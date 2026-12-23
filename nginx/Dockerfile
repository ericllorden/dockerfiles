
# Image officielle Nginx basée sur Alpine
FROM nginx:alpine

LABEL maintainer="Eric"
LABEL description="Image Nginx personnalisée"

# Copie du contenu web
COPY html/ /usr/share/nginx/html/

# Copie de la configuration Nginx
COPY config/nginx.conf /etc/nginx/conf.d/default.conf

# Port HTTP
EXPOSE 80

# Démarrage Nginx
CMD ["nginx", "-g", "daemon off;"]

