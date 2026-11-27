#!/bin/bash

export CONTRATO=0x5FbDB2315678afecb367f032d93F642f64180aa3
export RPC=http://127.0.0.1:8545
export H1=0x2111111111111111111111111111111111111111111111111111111111111111
export H2=0x3222222222222222222222222222222222222222222222222222222222222222
export KEY1=0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80
export KEY2=0x59c6995e998f97a5a0044966f0945389dc9e86dae88c7a8412f4603b6b78690d

#registrar el acta 1
cast send $CONTRATO "registrarActa(uint256,bytes32)" 1 $H1 --private-key $KEY1 --rpc-url $RPC

#verificar: 2 = Valida, 1 = HashNoCoincide, 0 = NoEncontrada
cast call $CONTRATO "verificarActa(uint256,bytes32)(uint8)" 1 $H1 --rpc-url $RPC
cast call $CONTRATO "verificarActa(uint256,bytes32)(uint8)" 1 $H2 --rpc-url $RPC
cast call $CONTRATO "verificarActa(uint256,bytes32)(uint8)" 999 $H1 --rpc-url $RPC

#rectificar y verificar
cast send $CONTRATO "rectificarActa(uint256,bytes32,string)" 1 $H2 "EXP-2026-001" --private-key $KEY1 --rpc-url $RPC
cast call $CONTRATO "verificarActa(uint256,bytes32)(uint8)" 1 $H1 --rpc-url $RPC
cast call $CONTRATO "verificarActa(uint256,bytes32)(uint8)" 1 $H2 --rpc-url $RPC

#leer el acta completa
cast call $CONTRATO "obtenerActa(uint256)((uint256,bytes32,uint256,uint256,uint256,address))" 1 --rpc-url $RPC

# intento registrar el acta 1 de nuevo con la otra key, deberia fallar porque no es registrador
cast send $CONTRATO "registrarActa(uint256,bytes32)" 1 $H1 --private-key $KEY2 --rpc-url $RPC
