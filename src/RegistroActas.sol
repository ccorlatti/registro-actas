// SPDX-License-Identifier: MIT
pragma solidity ^0.8.39;

contract RegistroActas {
    /**
     * Estructuras
     */
    struct Acta {
        uint256 idActa; //id del acta
        bytes32 hashVigente; //hash vigente del acta
        uint256 tsCierre; //momento de cierre original del acta
        uint256 timestampUltimaRectificacion; //timestamp de la última rectificación del acta
        uint256 version; //1 original, >2 rectificada
        address registradoPor; //dirección del registrador del acta
    }

    enum ResultadoVerificacion {
        NoEncontrada, // el acta no existe en el contrato
        HashNoCoincide, // existe, pero el hash difiere del vigente
        Valida // existe y el hash coincide
    }

    /**
     * Estado
     */

    address public immutable owner; //dirección del propietario del contrato
    mapping(address => bool) public registradores; //mapping de direcciones de registradores
    mapping(uint256 => Acta) public actas; //mapping de actas por id

    /**
     * --------------
     * Eventos
     * -----------------
     */
    event ActaRegistrada(uint256 indexed idActa, bytes32 hashVigente, address registradoPor, uint256 timestampCierre);

    event ActaRectificada(
        uint256 indexed idActa,
        bytes32 hashAnterior,
        bytes32 hashNuevo,
        uint256 version,
        string motivo,
        address registradoPor
    );

    event RegistradorActualizado(address indexed cuenta, bool habilitado);

    /**
     * --------------
     * Modificadores
     * -----------------
     */
    modifier soloOwner() {
        require(msg.sender == owner, "Solo el propietario puede ejecutar esta funcion");
        _;
    }

    modifier soloRegistrador() {
        require(registradores[msg.sender], "Solo un registrador puede ejecutar esta funcion");
        _;
    }

    /**
     * --------------
     * Constructor
     * -----------------
     */
    constructor() {
        owner = msg.sender;
    }

    /**
     * --------------
     * Funciones que cambian el estado
     * -----------------
     */
    /**
     * @notice habilita o deshabilita una cuenta como registrador de actas. Solo puede ser ejecutado por el propietario del contrato.
     * @param cuenta Dirección de la cuenta a habilitar o deshabilitar
     * @param habilitado Booleano que indica si la cuenta será habilitada o deshabilitada
     */
    function setRegistrador(address cuenta, bool habilitado) external soloOwner {
        registradores[cuenta] = habilitado;
        emit RegistradorActualizado(cuenta, habilitado);
    }

    /**
     * @notice Registra un acta en el contrato, chequea que no exista previamente. Emite ActaRegistrada si el registro es exitoso.
     * @param idActa Identificador único del acta
     * @param hashVigente Hash vigente del acta
     */
    function registrarActa(uint256 idActa, bytes32 hashVigente) external soloRegistrador {
        require(hashVigente != bytes32(0), "El hash del acta no puede ser nulo");
        require(actas[idActa].version == 0, "El acta ya existe");

        uint256 ahora = block.timestamp;
        actas[idActa] = Acta({
            idActa: idActa,
            hashVigente: hashVigente,
            tsCierre: ahora,
            timestampUltimaRectificacion: 0,
            version: 1,
            registradoPor: msg.sender
        });
        emit ActaRegistrada(idActa, hashVigente, msg.sender, ahora);
    }

    /**
     * @notice Reemplaza el hash vigente de un acta. El hash anterior no se borra: queda en el evento ActaRectificada para que se vea en los logs.
     * @param idActa Identificador único del acta
     * @param nuevoHash Nuevo hash vigente
     * @param motivo Código de resolución o expediente. No incluir datos personales.
     */
    function rectificarActa(uint256 idActa, bytes32 nuevoHash, string calldata motivo) external soloRegistrador {
        Acta storage acta = actas[idActa];
        require(acta.version != 0, "Acta no encontrada");
        require(nuevoHash != bytes32(0), "El hash del acta no puede ser nulo");
        require(nuevoHash != acta.hashVigente, "El nuevo hash es igual al vigente");
        require(bytes(motivo).length > 0, "Debe indicar un motivo de rectificacion");

        bytes32 hashAnterior = acta.hashVigente;
        acta.hashVigente = nuevoHash;
        acta.timestampUltimaRectificacion = block.timestamp;
        acta.version += 1;

        emit ActaRectificada(idActa, hashAnterior, nuevoHash, acta.version, motivo, msg.sender);
    }

    /**
     * --------------
     * funciones de solo lectura
     * -----------------
     */

    /**
     * @notice Verifica si un acta existe y si el hash coincide con el vigente.
     * @param idActa Identificador único del acta
     * @param hashCalculado Hash calculado del acta a verificar
     * @return resultado Resultado de la verificación: NoEncontrada, HashNoCoincide o Valida
     */
    function verificarActa(uint256 idActa, bytes32 hashCalculado)
        external
        view
        returns (ResultadoVerificacion resultado)
    {
        Acta storage acta = actas[idActa];

        if (acta.version == 0) {
            return ResultadoVerificacion.NoEncontrada;
        }
        if (acta.hashVigente != hashCalculado) {
            return ResultadoVerificacion.HashNoCoincide;
        }
        return ResultadoVerificacion.Valida;
    }

    /**
     * @notice Obtiene los datos de una acta existente.
     * @param idActa Identificador único del acta
     * @return acta Estructura con los datos de la acta
     */
    function obtenerActa(uint256 idActa) external view returns (Acta memory) {
        require(actas[idActa].version != 0, "Acta no encontrada");
        return actas[idActa];
    }
}
