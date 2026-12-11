# ArOS

Sistema Linux pequeno: Alpine + KDE Plasma, Firefox, Wine (apps Windows) e
apk/Flatpak (apps Linux). Projeto pessoal, sem ligacao com a Anthropic.

## Baixar
Em Releases: `aros-vm.iso` (VMware) ou `aros-pc.iso` (computador real).
Usuario `aros`, senha `aros`.

## Instalar
Abra "Instalar ArOS". "Disco inteiro" APAGA o disco escolhido (12 GB ou mais).
Dual boot: libere 20 GB nao alocados no Windows, desative Secure Boot e
Inicializacao Rapida, faca backup e escolha "Ao lado do Windows".

## Atualizacoes
O sistema instalado avisa quando ha versao nova. So precisa de internet.

## Claude (opcional)
Marque "Claude" na tela de boas-vindas: o Claude Code e baixado do repositorio
oficial da Anthropic e voce entra com a sua conta.

## Montar
Cada push monta e testa as ISOs no GitHub Actions.
