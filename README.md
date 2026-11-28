# Registro de actas

El objetivo de este contrato inteligente es poder registrar y verificar la integridad e inmutabilidad de actas en siu-guarani mediante hashes en la blockchain. 

Al cerrarse un acta en siu-guarani, se generara un hash de los datos asociados y se registra en este smart contract junto con el identificador de acta.

En determinadas oportunidades, por temas de negocio, un acta puede ser rectificada, este contrato tiene esta funcionalidad tambien, conserva el hash vigente de cada acta y permite rectificarlo dejando constancia del cambio en un evento.

Algo para destacar es que en la blockchain SOLO se guardan hashes y los identificadores de acta asociados, ningun otro dato.


## Contrato desplegado

**Red:** Sepolia

**Despliegue:** 0x109E129Db704FCabF05b49f5AE618a440bEefc82

**Link etherscan:** [`https://sepolia.etherscan.io/address/0x109E129Db704FCabF05b49f5AE618a440bEefc82`](https://sepolia.etherscan.io/address/0x109E129Db704FCabF05b49f5AE618a440bEefc82)

**Tramsaccion de creacion:** [`https://sepolia.etherscan.io/tx/0xd4f2cc8866cb864201973260bcc8cfc142b13d6702eb57640076c7869cf1de36`](https://sepolia.etherscan.io/tx/0xd4f2cc8866cb864201973260bcc8cfc142b13d6702eb57640076c7869cf1de36) 

Utilice la red Sepolia por ser una red de pruebas publica de Ethereum. Para obtener los ETH de prueba use el faucet: https://sepolia-faucet.pk910.de y como rpc use https://ethereum-sepolia-rpc.publicnode.com, el que vimos en clase.

Para el desarrollo utilice el framework Forge 1.10 con Solidity 0.8.39

## Funcionalidades

- **Gestión de registradores:** el owner del contrato puede habilitar o deshabilitar direcciones que podran registrar actas.
- **Registro de actas:** Cada registro de acta asocia un idActa con un hash. Cada idActa se puede registrar una unica vez.
- **Rectificación:** Se puede rectificar un acta actualizando el hash vigente indicando un motivo. La versión se incrementa en 1 y el evento `ActaRectificada` publica los hashes anterior y nuevo. 
- **Verificación:** determina si el acta no existe, si el hash no coincide o si es válido.
- **Consulta:** permite obtener los datos almacenados de un acta.

El contrato no guarda el historial completo de las actas, pero los eventos quedan disponibles en los registros de la blockchain.

## Estructura

- `src/RegistroActas.sol`: contrato
- `test/RegistroActas.t.sol`: algunas pruebas automatizadas
- `script/RegistroActas.s.sol`: script de despliegue
- `pruebas/pruebasConAnvil.sh`: ejemplo de interacción local usando Anvil
- `.github/`: configuración de GitHub Actions para ejecutar las pruebas en cada push al repositorio

## Evidencia de despliegue
```
ONCHAIN EXECUTION COMPLETE & SUCCESSFUL.

Deployed contracts (chain 11155111):
  RegistroActas  0x109E129Db704FCabF05b49f5AE618a440bEefc82
```

![alt text](image.png)

## Repositorio

* Repo en github: 
[`https://github.com/ccorlatti/registro-actas`](https://github.com/ccorlatti/registro-actas)

* Actions: [`https://github.com/ccorlatti/registro-actas/actions`](https://github.com/ccorlatti/registro-actas/actions)

## Diseño y estructura

### Que se guarda?

El contrato no almacena contenido de las actas ni datos personales de ningun tipo. Unicamente se guarda en el estado el idActa (identificador unico de acta) y su hash correspondiente.

### Variables de estado
Todas las variables de estado son publicas por lo que se puede ver sus valores publicamente.

* **owner**: es immmutable, se establece el valor en el constructor y nunca cambia.
* **registradores**: es un mapping y no una cuenta única, lo que permite rotar la cuenta que registra las actas. Se habilita una cuenta nueva y se deshabilita la anterior sin redesplegar el contrato, por lo que las actas ya registradas se conservan en el storage, con su `registradoPor` original.
* **actas**: es un mapping por idActa. Se eligió un mapping y no un array porque la consulta es siempre por id, con acceso directo y sin recorrer la colección.

### Modifiers control de acceso

**soloOwner** protege la gestion de permisos y **soloRegistrador** protege las funciones que escriben actas.
Las funciones de solo lectura no tienen modifier, son publicas a proposito.

### Estructura de datos

**struct Acta**

| Campo | Tipo | Descripción |
|---|---|---|
| `idActa` | `uint256` | Identificador en SIU-Guaraní |
| `hashVigente` | `bytes32` | Hash de la versión vigente |
| `tsCierre` | `uint256` | Timestamp del registro original |
| `timestampUltimaRectificacion` | `uint256` | 0 si nunca fue rectificada |
| `version` | `uint256` | 1 = original, 2 en adelante = rectificada, 0 = no existe |
| `registradoPor` | `address` | Cuenta que registró el acta |

**`enum ResultadoVerificacion`**: `NoEncontrada` (0), `HashNoCoincide` (1), `Valida` (2).

Para el resultado de la verificacion utilice un enum para poder distinguir en el caso negativo si es que no encuentra el acta o el hash no coincide. Segun lo que pude investigar no hay diferencia de costo respecto a un bool, ya que se almacena como un int de 8bits.

### Funciones

| Función | Acceso | Descripción |
|---|---|---|
| `setRegistrador(cuenta, habilitado)` | `soloOwner` | Habilita o deshabilita un registrador. Emite `RegistradorActualizado` |
| `registrarActa(idActa, hashVigente)` | `soloRegistrador` | Ancla el hash al cerrar el acta. Exige hash no nulo e id inexistente. Emite `ActaRegistrada` |
| `rectificarActa(idActa, nuevoHash, motivo)` | `soloRegistrador` | Reemplaza el hash vigente. Exige acta existente, hash no nulo y distinto del vigente, y motivo no vacío. Emite `ActaRectificada` |
| `verificarActa(idActa, hashCalculado)` | `view` | Devuelve `NoEncontrada`, `HashNoCoincide` o `Valida` |
| `obtenerActa(idActa)` | `view` | Devuelve el acta completa. Revierte si no existe |

### Flujo de uso

1. El owner despliega y habilita al registrador. 
2. Al cerrar un acta, Guaraní calcula el hash, lo guarda en su base y llama a `registrarActa`
3. Para verificar, recalcula el hash y llama a `verificarActa`. 
4. Si hay que corregir el acta, se llama a `rectificarActa` con el nuevo hash y el id de acta, se agrega un motivo con el expediente o resolucion.