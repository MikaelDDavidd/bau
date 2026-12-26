import BauCore
import SwiftUI

struct LoginView: View {
    let engine: Engine
    @State private var email = ""
    @State private var password = ""
    @State private var message: String?
    @State private var isWorking = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Image(systemName: "photo.stack")
                .font(.system(size: 34))
                .foregroundStyle(.tint)
                .padding(.vertical, 6)
                .accessibilityHidden(true)
            Text("Entre na sua galeria").font(.title3.weight(.semibold))
            Text("A mesma conta da aba Fotos do Home PC. A senha não fica guardada: ela só cria uma chave que serve para enviar.")
                .font(.callout)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            TextField("E-mail", text: $email).textContentType(.username)
            SecureField("Senha", text: $password).textContentType(.password).onSubmit(enter)
            if let message { Text(message).font(.callout).foregroundStyle(.red) }
            HStack {
                if isWorking { ProgressView().controlSize(.small) }
                Spacer()
                Button("Entrar", action: enter)
                    .buttonStyle(.glassProminent)
                    .keyboardShortcut(.defaultAction)
                    .disabled(email.isEmpty || password.isEmpty || isWorking)
            }
            Spacer()
        }
        .textFieldStyle(.roundedBorder)
        .padding(16)
    }

    private func enter() {
        guard !email.isEmpty, !password.isEmpty, !isWorking else { return }
        isWorking = true
        message = nil
        Task {
            do {
                try await engine.login(email: email, password: password)
            } catch BauError.wrongLogin {
                message = "E-mail ou senha não conferem."
            } catch BauError.offline {
                message = "O Home PC não respondeu. Ele está ligado?"
            } catch {
                message = "Não deu para entrar. Tente de novo."
            }
            password = ""
            isWorking = false
        }
    }
}
