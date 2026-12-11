# Incus amb OpenTofu/Terraform (proveïdor lxc/incus). Declara la infraestructura en lloc d'un guió.
#   tofu init && tofu apply        (o terraform init && terraform apply)
# Fa la mateixa feina que un perfil + launch, però amb estat i un graf de dependències.
terraform {
  required_providers {
    incus = {
      source  = "lxc/incus"
      version = ">= 0.3"  # consulta la versió actual al registre (lxc/incus); el 2026 ja hi ha la sèrie 1.x
    }
  }
}

provider "incus" {
  # Per defecte fa servir el socket local (el mateix que el client `incus`). Per a un servidor remot,
  # vegeu el bloc `remote { ... }` a la documentació del proveïdor.
}

# Contenidor de demostració amb els mateixos ajustos de seguretat que el perfil «segur».
resource "incus_instance" "demo" {
  name  = "tofu-demo"
  image = "images:ubuntu/26.04/cloud"

  config = {
    "security.privileged"       = "false"
    "security.idmap.isolated"   = "true"
    "limits.cpu"                = "1"
    "limits.memory"             = "512MiB"
    "cloud-init.user-data"      = <<-EOT
      #cloud-config
      packages: [nginx]
      runcmd:
        - [systemctl, enable, --now, nginx]
    EOT
  }

  device {
    name = "eth0"
    type = "nic"
    properties = {
      network                   = "incusbr0"
      "security.ipv4_filtering" = "true"
    }
  }
}

output "adreca" {
  value = incus_instance.demo.ipv4_address
}
