# Terraform: infraestructura base en Azure

Crea con un solo comando la infraestructura de la Parte 1 del laboratorio: una red privada, sus reglas de firewall y tres máquinas virtuales (dos servidores web Linux y un servidor Windows que alojará Active Directory).

- Proveedor: `azurerm` (~> 4.0)
- Región: `northcentralus`
- Total: 17 recursos

## Arquitectura

```mermaid
flowchart TD
    RG["Resource group<br/>lab-rg"] --> VNET["VNet lab-vnet<br/>10.0.0.0/16"]
    VNET --> SW["Subred web<br/>10.0.1.0/24"]
    VNET --> SA["Subred ad<br/>10.0.2.0/24"]
    NSGW["NSG web"] -. protege .-> SW
    NSGA["NSG ad"] -. protege .-> SA
    SW --> W1["lab-web-1<br/>NIC + IP pública"]
    SW --> W2["lab-web-2<br/>NIC + IP pública"]
    SA --> AD["lab-ad<br/>NIC + IP pública"]
```

## Los 17 recursos, por capas

| Capa | Recursos | Archivo |
|---|---|---|
| 1. Base (4) | Resource group, VNet, subred `web`, subred `ad` | `network.tf` |
| 2. Seguridad (4) | NSG web, NSG ad, 2 asociaciones NSG-subred | `network.tf` |
| 3. Conectividad (6) | 3 IPs públicas, 3 NICs | `compute.tf` |
| 4. Cómputo (3) | `lab-web-1` y `lab-web-2` (Ubuntu 22.04), `lab-ad` (Windows Server 2016 Gen1) | `compute.tf` |

| Concepto | Qué es |
|---|---|
| Resource group | Contenedor lógico. Borrarlo elimina todo lo que contiene |
| VNet | Red privada aislada dentro de Azure |
| Subred | Segmento de la VNet donde viven las VMs |
| NSG | Firewall: lista de reglas de entrada y salida, evaluadas por prioridad |
| Asociación | Vincula un NSG a una subred (sin ella el NSG no filtra nada) |
| IP pública | Dirección accesible desde internet (SKU Standard, estática) |
| NIC | Tarjeta de red de la VM: la conecta a una subred y le da sus IPs |
| VM | El servidor. Su disco se crea junto con ella |

## Archivos

| Archivo | Función |
|---|---|
| `providers.tf` | Versión de Terraform y del proveedor `azurerm` |
| `variables.tf` | Declara las variables (región, tallas, usuarios, IP de administración...) |
| `network.tf` | Resource group, VNet, subredes, NSGs y asociaciones |
| `compute.tf` | IPs públicas, NICs y las tres VMs |
| `outputs.tf` | IPs públicas y privadas que se muestran al terminar |
| `terraform.tfvars.example` | Plantilla de valores. Se copia a `terraform.tfvars` (ignorado por Git) |
| `.terraform.lock.hcl` | Fija la versión exacta del proveedor |

`terraform.tfstate`, `.terraform/`, `tfplan` y `terraform.tfvars` no se suben a Git.

## Red y seguridad

| Elemento | Rango | Direcciones |
|---|---|---|
| VNet | `10.0.0.0/16` | 65 536 |
| Subred `web` | `10.0.1.0/24` | 256 (Azure reserva 5) |
| Subred `ad` | `10.0.2.0/24` | 256 (Azure reserva 5) |

La VM de AD usa la IP privada fija `10.0.2.10`.

| NSG | Prioridad | Permite | Desde |
|---|---|---|---|
| web | 100 | 443 (HTTPS) | Internet |
| web | 110 | 22 (SSH) | IP del administrador |
| ad | 100 | 3389 (RDP) | IP del administrador |

Azure añade reglas por defecto (prioridades 65000 a 65500): permiten el tráfico interno de la VNet y bloquean el resto de la entrada desde internet.

## Cómo usarlo

Requisitos: Terraform >= 1.5, Azure CLI y una llave SSH en `~/.ssh/azure_lab.pub`.

```bash
az login --tenant <tu-tenant> --use-device-code
export ARM_SUBSCRIPTION_ID=$(az account show --query id -o tsv)
cp terraform.tfvars.example terraform.tfvars   # edita tu IP y la contraseña de Windows
terraform init
terraform plan -out=tfplan
terraform apply tfplan
terraform output
terraform destroy                               # al terminar cada sesión
```

## Costos

Con las tres VMs encendidas el gasto es de alrededor de 0.25 USD por hora (valor aproximado). La red, los NSG y el resource group son gratis. Conviene ejecutar `terraform destroy` al terminar cada sesión y comprobar con `az group exists -n lab-rg`.

## Decisiones y problemas resueltos

- **Región:** la suscripción Azure for Students tiene una política que solo permite algunas regiones. La serie B de VMs estaba restringida en `eastus2`, así que se usó `northcentralus`.
- **Tallas:** `Standard_B2ats_v2` para web (x64, 1 GB) y `Standard_D2s_v3` para AD (8 GB, acepta la imagen Gen1 que pide el enunciado).
- **Estado inconsistente:** un fallo de la API de Azure dejó una IP pública creada pero no registrada en el estado. Se resolvió con `terraform import`.
- **Tráfico interno:** la regla por defecto `AllowVnetInBound` deja pasar todo entre subredes. Se restringirá con reglas explícitas al configurar Active Directory.

## Semana 2 - Active Directory

### Qué se hizo
- `lab-ad` (Windows Server 2016) es controlador de dominio de `lab.internal` (NetBIOS `LAB`) con DNS integrado.
- OU `LabUsers` con los usuarios `ana`, `luis` y `maria`.
- Reglas NSG en `network.tf`: `allow-ldap-from-web` (389) y `allow-ldaps-from-web` (636), solo desde la subred web (`10.0.1.0/24`).

### Scripts (`scripts/`)
| Script | Qué hace |
|---|---|
| `start-session.sh` | Valida la sesión de Azure, exporta `ARM_SUBSCRIPTION_ID` y actualiza `admin_source_ip`. Se usa con `source`. |
| `ad-setup-1.ps1` | Instala el rol AD DS y crea el dominio. El servidor se reinicia al terminar. |
| `ad-setup-2.ps1` | Crea la OU `LabUsers` y los usuarios. Ejecutar después del reinicio. |

`Read-Host` pide las contraseñas al ejecutar; no están en el repositorio.

### Cómo recrear el laboratorio
1. `source scripts/start-session.sh`, luego `terraform apply` en `terraform/`.
2. RDP a `lab-ad` con `.\labadmin`. Ejecutar `ad-setup-1.ps1` (en dos bloques) y esperar el reinicio.
3. Reconectar con `LAB\labadmin` y ejecutar `ad-setup-2.ps1`.
4. `terraform destroy` al terminar: borra también el dominio, los scripts lo recrean.

### Prueba LDAP desde web-1
```bash
ssh -i ~/.ssh/azure_lab azureuser@<web_public_ip>
ldapwhoami -x -H ldap://10.0.2.10 -D "ana@lab.internal" -W
```
- Contraseña correcta: responde `u:LAB\ana`.
- Contraseña incorrecta: `Invalid credentials (49)`.
- `ldapsearch -b "OU=LabUsers,DC=lab,DC=internal"` lista los tres usuarios.

### Pendiente
- LDAPS (636): el AD aún no tiene certificado, por eso solo se probó el 389.
