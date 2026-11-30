# aws-cloud-architecture-vbm
Implementación de arquitectura web altamente disponible de 3 capas en AWS (EC2 Auto Scaling, ALB, RDS MySQL y S3) - CCY0010

# Arquitectura Web Altamente Disponible en AWS (CCY0010)

Implementación de una infraestructura web de tres capas desplegada en **Amazon Web Services (AWS Academy Learner Lab - `us-east-1`)** para la Evaluación Final Transversal de Cloud Computing.

- **Autor:** Vicente Briones Moreno (`VB` / `VBM`)
- **Región:** Norte de Virginia (`us-east-1`)
- **Zonas de Disponibilidad:** `us-east-1a` y `us-east-1b`

---

## Arquitectura Desplegada

![Diagrama de Arquitectura AWS](docs/arquitectura-aws-vb.png)

### Componentes de la Infraestructura

1. **Red Virtual (`proyecto-VBM-vpc` · `10.0.0.0/16`):**
   - 2 subredes públicas (`us-east-1a`, `us-east-1b`) enrutadas hacia el Internet Gateway (`proyecto-VBM-igw`).
   - 2 subredes privadas (`us-east-1a`, `us-east-1b`) aisladas de internet para la capa de datos.
2. **Seguridad (Principio de Menor Privilegio):**
   - `ServerGroup-VBM-VPC` (ALB): Permite tráfico entrante HTTP (`80`) desde `0.0.0.0/0`.
   - `SG-EC2-VBM` (EC2): Permite HTTP (`80`) únicamente desde el Security Group del ALB y SSH (`22`) desde una IPv4 administrativa (`/32`).
   - `SG-RDS-VBM` (RDS): Permite MySQL (`3306`) exclusivamente desde `SG-EC2-VBM`.
3. **Balanceo de Carga y Escalado Automático:**
   - **Application Load Balancer (`ALB-Web-VB`):** Distribuye el tráfico HTTP entre ambas zonas de disponibilidad hacia `TG-Web-VB`.
   - **Auto Scaling Group (`ASG-Web-VB`):** Mantiene entre `2` y `4` instancias `t2.micro` (Amazon Linux 2023 + Apache + PHP) con política de seguimiento de objetivo al `50%` de utilización promedio de CPU (`CPU-50-VB`).
4. **Persistencia y Almacenamiento:**
   - **Amazon RDS (`db-rds-vb`):** Motor MySQL (`db.t4g.micro`, 20 GiB `gp2`) desplegado sobre `db-subnet-group-vbm` (Multi-AZ subnet group, instancia Single-AZ por restricción de cuota académica `Pvoclabs2`) con copias de seguridad automáticas habilitadas.
   - **Amazon S3 (`bucket-vbm-2026`):** Almacenamiento de objetos estáticos servido directamente al cliente vía HTTPS.

---

## Estructura del Repositorio

- `app/index.php`: Código fuente de la aplicación web en PHP (consulta de metadatos IMDSv2 de EC2, renderizado de activo estático desde S3 y CRUD básico de persistencia contra RDS MySQL).
- `scripts/user-data.sh`: Script de aprovisionamiento automatizado (*Bootstrap*) ejecutado por el Launch Template (`LT-Web-VB`) al iniciar cada instancia EC2.
- `docs/arquitectura-aws-vb.png`: Diagrama oficial de referencia de la arquitectura implementada.
