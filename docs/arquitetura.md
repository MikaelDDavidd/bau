# Arquitetura

Swift 6, AppKit para barra e janelas, SwiftUI para o conteúdo, pacote SwiftPM sem dependências. macOS 26+. Sem daemon, sem helper.

| Alvo | Faz | Depende de |
|---|---|---|
| `BauCore` | conversa com a galeria, fontes (app Fotos e pastas), comprovantes, limpeza | nada |
| `Bau` | item na barra, painel, ajustes, janela de limpeza, abrir no login | `BauCore` |

Um aviso do macOS (biblioteca mudou, pasta mudou, Mac acordou, tomada) agenda uma rodada. A rodada lista o que falta pelos comprovantes (`~/Library/Application Support/Bau/guardados.txt`), e cada item passa por impressão digital, pergunta à galeria e envio. Item do iCloud é baixado para a pasta temporária e apagado em seguida. Decisões em `docs/adr/003-bau-envia-pelo-tunel.md` e `004-bau-endereco-do-servidor.md`.

O ícone pede um lugar perto do relógio na primeira vez (`BarPlacement`): item novo nasce à esquerda de todos, que no notch é fora de vista.
