# 004: a pessoa informa o endereço do servidor do Baú

**Contexto:** os apps foram abertos ao público, e o endereço fixo `127.0.0.1:2283` só servia a quem tem um túnel.
**Decisão:** campo de endereço na tela de entrada, com `127.0.0.1:2283` de padrão. Sem criptografia só no próprio Mac, na rede de casa ou no Tailscale; fora disso, apenas https. O endereço só muda fora da conta, e cada servidor tem o seu registro de enviados.
**Alternativas:** publicar sem o Baú; publicar com o endereço fixo.
**Consequência:** substitui a parte da 003 que fixava o endereço. Na rede de casa o macOS pede a permissão de rede local.
