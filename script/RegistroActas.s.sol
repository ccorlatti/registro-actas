// SPDX-License-Identifier: MIT
pragma solidity ^0.8.39;

import {Script, console} from "forge-std/Script.sol";
import {RegistroActas} from "../src/RegistroActas.sol";

contract RegistroActasScript is Script {
    function run() external returns (RegistroActas registro) {
        /**
         * @notice Dirección del registrador, esta seria del siu-guarani que es el que va a registrar las actas.
         * @dev lo puse en un .env para no dejarla en el codigo.
         */
        address registrador = vm.envAddress("REGISTRADOR_ADDRESS");

        vm.startBroadcast();
        registro = new RegistroActas();
        registro.setRegistrador(registrador, true);
        vm.stopBroadcast();

        console.log("RegistroActas desplegado en:", address(registro));
        console.log("Registrador habilitado:", registrador);
    }
}
