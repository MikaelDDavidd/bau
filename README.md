# Baú

<img src="docs/img/bau-icone.png" width="96" alt="Ícone do Baú">

App nativo de barra de menu que copia as fotos e os vídeos do Mac para um servidor Immich seu. Para o macOS 26 ou mais novo, em Mac com Apple Silicon. Escrito em Swift, sem dependências de terceiros.

**Site:** [bau.mikaeldavid.dev](https://bau.mikaeldavid.dev) · **Baixar:** [Bau.dmg](https://github.com/MikaelDDavidd/bau/releases/latest/download/Bau.dmg)

## Instalar

1. Baixe o [Bau.dmg](https://github.com/MikaelDDavidd/bau/releases/latest/download/Bau.dmg).
2. Abra o arquivo e arraste o app para **Aplicativos**.
3. Abra de lá. O ícone aparece na barra de menu; ele não fica no Dock.

O instalador é assinado e notarizado pela Apple (CURRALTECH LTDA). A interface está em português. Para desinstalar, escolha **Sair** no app e arraste-o para o Lixo.

## O que faz

![Site do Baú com o baú e as fotos](docs/img/bau.jpg)

- Precisa de um servidor [Immich](https://immich.app) 4 acessível pelo Mac.
- Envia o que ainda não está lá, do app Fotos e das pastas escolhidas. Arrastar um arquivo para o ícone envia na hora.
- Na entrada, informe o endereço do servidor. Sem criptografia só no próprio Mac, na rede de casa ou no Tailscale; fora disso, `https`.
- A senha não é guardada: ela cria uma chave que envia e lê o espaço livre, guardada no Keychain.
- **Limpar do Mac** só quando você pedir, depois de o servidor confirmar cada item. Foto vai para Apagados Recentemente, arquivo vai para o Lixo. Com o iCloud Fotos ligado, a foto também sai do iPhone.
- Só o original é enviado. Edições feitas no app Fotos e o álbum Oculto ficam de fora.

## Compilar

Precisa do Xcode 26 ou mais novo.

```sh
scripts/build.sh      # monta o app em dist/
scripts/instalar.sh   # compila e instala em /Applications
scripts/check.sh      # SwiftLint, build e testes (precisa do swiftlint)
```

Sem certificado de desenvolvedor no chaveiro, o app sai com assinatura local, que o macOS trata como outro app a cada versão.

| Pasta | Conteúdo |
|---|---|
| `Sources/` | o app e o `Core` testado |
| `icons/` | `gerar.py` escreve o ícone no formato do Icon Composer |
| `site/` | o site, estático |
| `docs/` | produto, arquitetura, decisões, engenharia e segurança |

## Privacidade

Não coleta dados. Usa a rede apenas com o servidor que você informar.

## Licença

[MIT](LICENSE).
