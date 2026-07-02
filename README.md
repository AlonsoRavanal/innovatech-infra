# ☸️ Innovatech Infra

Repositorio de manifiestos Kubernetes para el despliegue del sistema de microservicios de **Innovatech Chile**. Contiene toda la infraestructura declarativa necesaria para orquestar los servicios de ventas, despachos y el frontend en un clúster K3s.

---

## 📋 Tabla de contenidos

- [Arquitectura](#arquitectura)
- [Estructura del repositorio](#estructura-del-repositorio)
- [Requisitos previos](#requisitos-previos)
- [Preparación del entorno](#preparación-del-entorno)
- [Ejecución del pipeline](#ejecución-del-pipeline)
- [Verificación del despliegue](#verificación-del-despliegue)
- [Acceso al frontend](#acceso-al-frontend)
- [Comandos útiles](#comandos-útiles)
- [Manifiestos](#manifiestos)

---

## 🏗 Arquitectura

El sistema está compuesto por los siguientes servicios desplegados en Kubernetes:

```
Internet
    │
    ▼
┌─────────────────────────────────────┐
│  LoadBalancer (frontend-lb-svc :80) │
└──────────────────┬──────────────────┘
                   │
                   ▼
        ┌──────────────────┐
        │  Frontend Nginx  │  (puerto 8080 interno)
        │  Proxy inverso   │
        └────────┬─────────┘
                 │
        ┌────────┴─────────┐
        ▼                  ▼
┌──────────────┐   ┌──────────────────┐
│ backend-venta│   │backend-despacho  │
│   :8080      │   │    :8081         │
└──────┬───────┘   └────────┬─────────┘
       │                    │
       ▼                    ▼
┌──────────────┐   ┌──────────────────┐
│  db-ventas   │   │  db-despachos    │
│  MySQL :3306 │   │  MySQL :3306     │
└──────────────┘   └──────────────────┘
```

Todos los servicios internos utilizan **ClusterIP** y se comunican mediante el DNS interno de Kubernetes (CoreDNS). Solo el frontend es accesible desde el exterior a través del **LoadBalancer**.

---

## 📁 Estructura del repositorio

```
innovatech-infra/
├── backend/
│   ├── deployment.yaml         # Deployments de backend-venta y backend-despacho
│   └── service.yaml            # Servicios ClusterIP para los backends
├── base-datos/
│   ├── db-deployment.yaml      # Deployments y servicios de MySQL (ventas y despachos)
│   ├── pvc.yaml                # PersistentVolumeClaims para persistencia de datos
│   └── secrets.yaml            # Credenciales de base de datos (Kubernetes Secret)
├── frontend/
│   ├── frontend-deployment.yaml  # Deployment del frontend React+Nginx
│   └── frontend-service.yaml     # LoadBalancer para exponer el frontend
└── global/
    ├── hpa.yaml                # HorizontalPodAutoscaler para los backends
    └── pipeline-local.sh       # Script de automatización del despliegue completo
```

---

## ✅ Requisitos previos

- Acceso SSH al servidor con K3s configurado
- `kubectl` apuntando al clúster K3s correcto
- `docker` o `podman` disponible en el servidor
- Registry local corriendo en `localhost:5000`
- Repositorios de los servicios clonados en el servidor:
  - `innovatech-backend-venta`
  - `innovatech-backend-despacho`
  - `innovatech-frontend-despachos`

---

## 🚀 Preparación del entorno

### 1. Conectarse al servidor

```bash
ssh user7@elservidor.redirectme.net
```

### 2. Ir al directorio de trabajo

```bash
cd /repository/user7/EP3
```

### 3. Clonar los repositorios de los servicios

```bash
git clone https://github.com/AlonsoRavanal/innovatech-backend-venta.git
git clone https://github.com/AlonsoRavanal/innovatech-backend-despacho.git
git clone https://github.com/AlonsoRavanal/innovatech-frontend-despachos.git
```

### 4. Clonar este repositorio

```bash
git clone https://github.com/AlonsoRavanal/innovatech-infra.git
```

### 5. Extraer los manifiestos a la raíz del directorio de trabajo

Los archivos deben quedar en el mismo nivel que las carpetas de los repositorios de los servicios:

```bash
cp innovatech-infra/backend/deployment.yaml .
cp innovatech-infra/backend/service.yaml .
cp innovatech-infra/base-datos/db-deployment.yaml .
cp innovatech-infra/base-datos/pvc.yaml .
cp innovatech-infra/base-datos/secrets.yaml .
cp innovatech-infra/frontend/frontend-deployment.yaml .
cp innovatech-infra/frontend/frontend-service.yaml .
cp innovatech-infra/global/hpa.yaml .
cp innovatech-infra/global/pipeline-local.sh .
```

La estructura final del directorio de trabajo debe verse así:

```
/repository/user7/EP3/
├── deployment.yaml
├── service.yaml
├── db-deployment.yaml
├── pvc.yaml
├── secrets.yaml
├── frontend-deployment.yaml
├── frontend-service.yaml
├── hpa.yaml
├── pipeline-local.sh
├── innovatech-backend-venta/
├── innovatech-backend-despacho/
└── innovatech-frontend-despachos/
```

### 6. Verificar la conexión al clúster K3s

```bash
kubectl config current-context
```

Debe mostrar `user7@k3s-local`. Si no, contactar al administrador del servidor.

### 7. Verificar permisos

```bash
kubectl auth can-i create deployments
```

Debe responder `yes`.

---

## ▶️ Ejecución del pipeline

### Otorgar permisos de ejecución al script

```bash
chmod +x pipeline-local.sh
```

### Ejecutar el pipeline completo

```bash
./pipeline-local.sh
```

El script realiza automáticamente los siguientes pasos:

1. **Build** — construye las tres imágenes Docker desde los repositorios locales
2. **Push** — publica las imágenes en el registry local (`localhost:5000`)
3. **Apply** — aplica todos los manifiestos Kubernetes en el orden correcto:
   - `secrets.yaml` → credenciales de BD
   - `pvc.yaml` → volúmenes persistentes
   - `db-deployment.yaml` → bases de datos MySQL
   - `service.yaml` → servicios internos de los backends
   - `frontend-service.yaml` → LoadBalancer del frontend
   - `deployment.yaml` → backends de ventas y despachos
   - `frontend-deployment.yaml` → frontend React
   - `hpa.yaml` → autoescalado horizontal
4. **Rollout** — espera a que todos los Deployments terminen correctamente
5. **Estado final** — muestra el estado de todos los pods, servicios, HPA y PVC

> Durante el build, si el sistema solicita seleccionar una imagen, elegir siempre las opciones `docker.io/...`.

---

## 🔍 Verificación del despliegue

### Ver el estado de todos los recursos

```bash
kubectl get deploy,svc,hpa,pods -o wide
```

Se deben ver 5 Deployments en estado `1/1 Ready`:
- `backend-venta`
- `backend-despacho`
- `frontend-despachos`
- `mysql-ventas`
- `mysql-despachos`

### Verificar que el frontend está respondiendo

```bash
curl http://<IP-del-LoadBalancer>
```

Debe retornar el HTML del frontend. La IP del LoadBalancer se obtiene de la columna `EXTERNAL-IP` del servicio `frontend-lb-svc`.

### Ver logs de un servicio

```bash
# Últimas 30 líneas del frontend
kubectl logs deploy/frontend-despachos --tail=30

# Últimas 30 líneas del backend de ventas
kubectl logs deploy/backend-venta --tail=30

# Últimas 30 líneas del backend de despachos
kubectl logs deploy/backend-despacho --tail=30
```

### Verificar métricas de CPU y memoria

```bash
kubectl top pods
```

### Verificar estado del autoescalado

```bash
kubectl get hpa
kubectl describe hpa backend-venta
kubectl describe hpa backend-despacho
```

---

## 🌐 Acceso al frontend

El frontend no es accesible directamente desde Internet. Para acceder desde el navegador se usa un **túnel SSH**:

```bash
ssh -L 8080:<IP-del-LoadBalancer>:80 user7@elservidor.redirectme.net
```

Luego abrir el navegador en:

```
http://localhost:8080
```

---

## 🛠 Comandos útiles

```bash
# Ver todos los pods del namespace
kubectl get pods

# Ver historial de eventos (útil para depurar)
kubectl get events --sort-by=.lastTimestamp

# Reiniciar un deployment
kubectl rollout restart deployment/backend-venta

# Verificar que el rollout fue exitoso
kubectl rollout status deployment/backend-venta

# Eliminar todos los recursos (sin borrar volúmenes)
kubectl delete -f deployment.yaml -f frontend-deployment.yaml \
  -f service.yaml -f frontend-service.yaml \
  -f db-deployment.yaml -f hpa.yaml

# Eliminar también los volúmenes persistentes (borra datos de BD)
kubectl delete -f pvc.yaml
```

---

## 📄 Manifiestos

### `deployment.yaml` — Backends
Define los Deployments de `backend-venta` (puerto 8080) y `backend-despacho` (puerto 8081). Cada uno incluye límites de CPU/memoria, variables de entorno con referencias a Secrets, y un `readinessProbe` para asegurar que el pod recibe tráfico solo cuando está listo.

### `service.yaml` — Servicios internos de los backends
Define dos servicios `ClusterIP` (`backend-ventas` y `backend-despachos`) que permiten la comunicación interna entre el frontend y los backends a través del DNS de Kubernetes.

### `db-deployment.yaml` — Bases de datos
Define los Deployments de `mysql-ventas` y `mysql-despachos` (MySQL 8.0), junto a sus servicios `ClusterIP` (`db-ventas` y `db-despachos`). Usa PersistentVolumeClaims para garantizar que los datos sobrevivan reinicios de pods.

### `pvc.yaml` — Almacenamiento persistente
Define dos `PersistentVolumeClaim` de 256Mi cada uno usando `storageClassName: local-path`. Asegura la persistencia de datos de MySQL independientemente del ciclo de vida de los pods.

### `secrets.yaml` — Credenciales
Recurso `Secret` de tipo `Opaque` que almacena el usuario y contraseña de MySQL. Los Deployments referencian este Secret en vez de escribir credenciales directamente en los manifiestos.

### `frontend-deployment.yaml` — Frontend
Deployment del frontend React servido por Nginx (`nginx-unprivileged:alpine`) en el puerto 8080. Actúa como proxy inverso hacia los backends usando el DNS interno de Kubernetes.

### `frontend-service.yaml` — Exposición del frontend
Servicio `LoadBalancer` que expone el frontend en el puerto 80. Es el único punto de acceso externo al sistema.

### `hpa.yaml` — Autoescalado horizontal
Define dos `HorizontalPodAutoscaler` para los backends. Configurados con mínimo 1 réplica, máximo 3, y objetivo de utilización de CPU del 60%. Si el consumo supera ese umbral, Kubernetes crea réplicas adicionales automáticamente.

### `pipeline-local.sh` — Automatización
Script bash que automatiza el ciclo completo: build de imágenes → push al registry local → apply de manifiestos → espera de rollouts → estado final del clúster.