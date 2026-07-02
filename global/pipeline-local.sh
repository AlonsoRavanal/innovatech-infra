set -e

echo "Iniciando el pipeline local de InnovaTech..."

echo "Construyendo imágenes de manera local..."
docker build -t localhost:5000/backend-venta:latest ./innovatech-backend-venta
docker build -t localhost:5000/backend-despacho:latest ./innovatech-backend-despacho
docker build -t localhost:5000/frontend-despachos:latest ./innovatech-frontend-despachos

echo "Subiendo imágenes al registry local..."
docker push localhost:5000/backend-venta:latest
docker push localhost:5000/backend-despacho:latest
docker push localhost:5000/frontend-despachos:latest

echo "Aplicando manifiestos de Kubernetes..."

kubectl apply -f secrets.yaml
kubectl apply -f pvc.yaml
kubectl apply -f db-deployment.yaml
kubectl apply -f service.yaml
kubectl apply -f frontend-service.yaml
kubectl apply -f deployment.yaml
kubectl apply -f frontend-deployment.yaml
kubectl apply -f hpa.yaml

echo "Esperando a que los contenedores estén listos (Rollout)..."
kubectl rollout status deployment/mysql-ventas
kubectl rollout status deployment/mysql-despachos
kubectl rollout status deployment/backend-venta
kubectl rollout status deployment/backend-despacho
kubectl rollout status deployment/frontend-despachos

echo "=========================================="
echo "La pipeline se ha ejecutado correctamente. Estado final:"
echo "=========================================="
kubectl get pods,svc,hpa,pvc