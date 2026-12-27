# Segurança

Tipo: desktop nativo Mac. Fala só com o servidor Immich que a pessoa informa (padrão `127.0.0.1:2283`).

## Ameaças
1. Apagar do Mac algo que não está guardado.
2. Vazar a senha ou a chave da galeria.
3. Outro código rodar dentro do app (biblioteca injetada).
4. Rebuild com assinatura diferente fazer o macOS tratar o app como outro.

## Regras
- http só para o próprio Mac, rede de casa ou Tailscale (`ServerAddress`); fora disso, https. Trocar de servidor exige sair da conta, para a chave de um nunca ir para outro.
- A senha só existe durante a entrada. O que fica, no Keychain, é uma chave que envia e lê o espaço livre; não vê, baixa nem apaga fotos.
- Apagar passa sempre por `Cleaner.confirmed` e pelo Lixo ou por Apagados Recentemente. A tela avisa que o servidor passa a ter a única cópia.
- Sem shell, sem `sudo`. A única permissão pedida é a do app Fotos.
- Hardened runtime ligado, sem `disable-library-validation` e sem `get-task-allow`.
- Nada de dado pessoal em log.
