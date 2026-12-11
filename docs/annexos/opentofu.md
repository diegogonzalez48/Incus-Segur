# Annex C · Incus amb OpenTofu

Els perfils i els guions d'aquesta guia ja fan laboratoris reproduïbles. Quan vulguis gestionar la
infraestructura amb **estat** i un **graf de dependències** (crear, modificar i destruir amb seguiment
dels canvis), Incus té un proveïdor oficial per a **Terraform/OpenTofu**: `lxc/incus`.

## Proveïdor i exemple

El proveïdor es publica al registre de Terraform com a `lxc/incus` i funciona tant amb Terraform com amb
OpenTofu. El 2026 ja hi ha la sèrie 1.x; consulta la versió actual al registre.

```hcl title="exemples/opentofu/main.tf"
--8<-- "exemples/opentofu/main.tf"
```

```bash
cd exemples/opentofu
tofu init          # o terraform init
tofu apply         # crea el contenidor; tofu destroy per esborrar-lo
```

!!! note "Quan val la pena respecte d'un guió"
    Un guió amb `incus launch` és imperatiu: fa els passos un darrere l'altre. OpenTofu és declaratiu:
    descrius l'estat desitjat i l'eina calcula què crear, canviar o esborrar, amb un fitxer d'estat. Per
    a laboratoris petits, els perfils i guions d'aquesta guia són més senzills; OpenTofu llueix quan
    gestiones molta infraestructura o la comparteixes amb un equip, i enllaça amb el que es veu amb
    Terraform/OpenTofu en altres mòduls.

!!! warning "Validat només sintàcticament"
    L'exemple d'aquest annex s'ha revisat sintàcticament (claus i estructura HCL), però **no** s'ha
    aplicat en aquest entorn. Prova'l a la VM de laboratori amb `tofu init && tofu apply` i ajusta la
    versió del proveïdor a la que hi hagi al registre.

## Autoavaluació

??? question "Quina diferència hi ha entre un guió amb `incus launch` i OpenTofu?"
    El guió és imperatiu (executa passos); OpenTofu és declaratiu (descrius l'estat desitjat i manté un
    fitxer d'estat per saber què crear, canviar o destruir). OpenTofu brilla amb molta infraestructura o
    treball en equip.

??? question "El mateix proveïdor serveix per a Terraform i per a OpenTofu?"
    Sí: `lxc/incus` és compatible amb tots dos. Pots fer servir `terraform` o `tofu` indistintament amb
    la mateixa configuració.
