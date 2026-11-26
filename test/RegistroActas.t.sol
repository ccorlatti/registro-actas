// SPDX-License-Identifier: MIT
pragma solidity ^0.8.39;

import {Test} from "forge-std/Test.sol";
import {RegistroActas} from "../src/RegistroActas.sol";

contract RegistroActasTest is Test {
    RegistroActas internal registro;

    address internal owner = makeAddr("owner");
    address internal registrador = makeAddr("registrador");
    address internal ladronzuelo = makeAddr("ladronzuelo");

    uint256 internal constant ID_ACTA = 123;
    bytes32 internal constant HASH_A = keccak256("ACT-2026-00125-contenido");
    bytes32 internal constant HASH_B = keccak256("ACT-2026-00125-otro-contenido");

    function setUp() public {
        vm.warp(1_700_000_000);

        vm.prank(owner);
        registro = new RegistroActas();

        // El contrato arranca sin registradores: se habilita uno explícitamente.
        vm.prank(owner);
        registro.setRegistrador(registrador, true);
    }

    // ---------------------------------------------------------------
    // gestión de registradores
    // ---------------------------------------------------------------

    function test_SetRegistradorSoloOwner() public {
        vm.prank(ladronzuelo);
        vm.expectRevert(bytes("Solo el propietario puede ejecutar esta funcion"));
        registro.setRegistrador(ladronzuelo, true);
    }

    function test_RegistradorNoPuedeHabilitarOtros() public {
        vm.prank(registrador);
        vm.expectRevert(bytes("Solo el propietario puede ejecutar esta funcion"));
        registro.setRegistrador(ladronzuelo, true);
    }

    // ---------------------------------------------------------------
    // registrarActa
    // ---------------------------------------------------------------

    function test_RegistrarActaCaminoFeliz() public {
        vm.prank(registrador);
        registro.registrarActa(ID_ACTA, HASH_A);

        RegistroActas.Acta memory acta = registro.obtenerActa(ID_ACTA);

        assertEq(acta.idActa, ID_ACTA);
        assertEq(acta.hashVigente, HASH_A);
        assertEq(acta.tsCierre, block.timestamp);
        assertEq(acta.timestampUltimaRectificacion, 0);
        assertEq(acta.version, 1);
        assertEq(acta.registradoPor, registrador);
    }

    function test_RegistrarActaSiNoEsRegistrador() public {
        vm.prank(ladronzuelo);
        vm.expectRevert(bytes("Solo un registrador puede ejecutar esta funcion"));
        registro.registrarActa(ID_ACTA, HASH_A);
    }

    function test_RegistrarActaSiYaExiste() public {
        vm.startPrank(registrador);
        registro.registrarActa(ID_ACTA, HASH_A);

        vm.expectRevert(bytes("El acta ya existe"));
        registro.registrarActa(ID_ACTA, HASH_B);
        vm.stopPrank();

        // me fijo el hash como quedo
        assertEq(uint8(registro.verificarActa(ID_ACTA, HASH_A)), uint8(RegistroActas.ResultadoVerificacion.Valida));
    }

    function test_RegistrarActaConHashVacio() public {
        vm.prank(registrador);
        vm.expectRevert(bytes("El hash del acta no puede ser nulo"));
        registro.registrarActa(ID_ACTA, bytes32(0));
    }

    // ---------------------------------------------------------------
    // verificarActa
    // ---------------------------------------------------------------

    function test_VerificarActaValida() public {
        vm.prank(registrador);
        registro.registrarActa(ID_ACTA, HASH_A);

        assertEq(uint8(registro.verificarActa(ID_ACTA, HASH_A)), uint8(RegistroActas.ResultadoVerificacion.Valida));
    }

    function test_VerificarActaHashNoCoincide() public {
        vm.prank(registrador);
        registro.registrarActa(ID_ACTA, HASH_A);

        assertEq(
            uint8(registro.verificarActa(ID_ACTA, HASH_B)), uint8(RegistroActas.ResultadoVerificacion.HashNoCoincide)
        );
    }

    // ---------------------------------------------------------------
    // obtenerActa
    // ---------------------------------------------------------------

    function test_ObtenerActaQueNoExiste() public {
        vm.expectRevert(bytes("Acta no encontrada"));
        registro.obtenerActa(999);
    }

    // ---------------------------------------------------------------
    // rectificarActa
    // ---------------------------------------------------------------

    function test_RectificarActaCaminoFeliz() public {
        vm.prank(registrador);
        registro.registrarActa(ID_ACTA, HASH_A);

        vm.warp(block.timestamp + 1 days);

        vm.expectEmit(true, false, false, true);
        emit RegistroActas.ActaRectificada(ID_ACTA, HASH_A, HASH_B, 2, "EXP-2026-001", registrador);

        vm.prank(registrador);
        registro.rectificarActa(ID_ACTA, HASH_B, "EXP-2026-001");

        RegistroActas.Acta memory acta = registro.obtenerActa(ID_ACTA);
        assertEq(acta.hashVigente, HASH_B);
        assertEq(acta.version, 2);
        assertEq(acta.timestampUltimaRectificacion, block.timestamp);
        assertEq(acta.tsCierre, block.timestamp - 1 days); // el cierre original no cambia
    }

    function test_VerificarActaTrasRectificacion() public {
        vm.startPrank(registrador);
        registro.registrarActa(ID_ACTA, HASH_A);
        registro.rectificarActa(ID_ACTA, HASH_B, "EXP-1");
        vm.stopPrank();

        // El hash original ya no es el vigente, el nuevo sí
        assertEq(
            uint8(registro.verificarActa(ID_ACTA, HASH_A)), uint8(RegistroActas.ResultadoVerificacion.HashNoCoincide)
        );
        assertEq(uint8(registro.verificarActa(ID_ACTA, HASH_B)), uint8(RegistroActas.ResultadoVerificacion.Valida));
    }
}
