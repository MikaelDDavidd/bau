import Foundation

/// O que dizer em cada estado: uma linha do que está acontecendo e outra do que fazer.
struct StatusText {
    let title: String
    let detail: String

    init(_ state: Engine.State, lastRun: Date? = nil) {
        (title, detail) = switch state {
        case .needsLogin: ("Entre na sua galeria", "")
        case .ready: ("Pronto para começar", "Suas fotos e vídeos vão para o seu servidor. Nada é apagado do Mac.")
        case .scanning: ("Procurando fotos novas", "")
        case .sending(let progress): ("Guardando \(progress.done + 1) de \(progress.total)", "")
        case .saved: ("Tudo guardado", Self.last(lastRun))
        case .paused: ("Envio pausado", "")
        case .waiting(let problem): Self.problem(problem)
        }
    }

    private static func last(_ date: Date?) -> String {
        guard let date else { return "" }
        return "Conferido \(date.formatted(.relative(presentation: .named)))"
    }

    private static func problem(_ problem: Engine.Problem) -> (String, String) {
        switch problem {
        case .offline: ("Servidor fora do ar", "Continuo de onde parei quando ele voltar.")
        case .key: ("A galeria pediu para entrar de novo", "Saia da conta nos Ajustes e entre outra vez.")
        case .photosDenied: ("Sem acesso ao app Fotos", "Libere em Ajustes do Sistema, Privacidade, Fotos.")
        case .battery: ("Esperando a tomada", "O envio volta quando o Mac estiver carregando.")
        case .someFailed(let count): (count == 1 ? "1 item não foi" : "\(count) itens não foram", "Tento de novo em 2 horas.")
        }
    }
}
