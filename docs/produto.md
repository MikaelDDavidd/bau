# Produto

## O que é
Guarda as fotos e os vídeos do Mac num servidor Immich próprio.

## Entra na v1
Envio automático do app Fotos e das pastas escolhidas para o Immich no endereço informado; arrastar para o ícone envia na hora; pausar; só na tomada; pular capturas de tela (no app Fotos e nas pastas); últimas guardadas e espaço livre no servidor; limpar do Mac o que já está guardado.

## Fica de fora
Edições feitas no app Fotos (só o original vai), álbum Oculto, trazer fotos de volta para o Mac, limpeza automática, notificações, atualização automática, App Store.

## Regras de negócio
1. Só envia depois do primeiro "Começar" e nunca manda a mesma foto duas vezes.
2. A limpeza só acontece quando a pessoa manda. Antes de cada uma, a galeria confirma que tem todas as partes do item, fora da lixeira dela; arquivo de pasta ainda precisa estar igual ao que foi enviado.
3. Nada é apagado de vez: foto vai para Apagados Recentemente, arquivo vai para o Lixo. Foto editada nunca entra na limpeza.

## Critérios de pronto
- Parado: até 40 MB de memória e 0,1% de CPU, sem relógio rodando.
- `scripts/check.sh` passa sem aviso.

## Para quem
Quem usa macOS 26 ou mais novo em Mac com Apple Silicon. Código aberto, licença MIT.
