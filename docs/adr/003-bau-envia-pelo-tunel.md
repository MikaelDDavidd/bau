# 003: o Baú envia pelo túnel, pela API de envio do Immich 4

**Contexto:** guardar as fotos do Mac no Home PC, sem sair da rede de casa e sem pesar.
**Decisão:** falar com `127.0.0.1:2283`, o túnel SSH que já existe, e usar `POST /api/uploads`, que recebe o arquivo direto do disco e confere a impressão digital.
**Alternativas:** `https://home.local:2443` (pede permissão de rede local e certificado próprio); o formulário antigo `POST /api/assets` (obriga a montar uma cópia do vídeo no disco); o programa de linha de comando do Immich (Node, dezenas de MB, sem o app Fotos).
**Consequência:** sem o túnel não há envio, e o Baú espera. `/api/uploads` é marcada como nova no Immich 4: rodar `GalleryTests` antes de atualizar o servidor.
