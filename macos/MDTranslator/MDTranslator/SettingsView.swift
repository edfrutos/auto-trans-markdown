// SettingsView.swift — Configuración de API keys y carpeta de salida para MD Translator.
// Se muestra en primera ejecución (sin keys en Keychain) y desde el menú ⌘,.
// Las keys se guardan en el Keychain del sistema, nunca en disco ni en logs.
// Phase 24: PREF-01 selector modelo OpenAI, PREF-02 tono por defecto,
//           PREF-03 URL base alternativa (Keychain).
// Phase 29: SETTINGS-01 — usa @Environment(\.dismiss); funciona tanto como Settings scene
//           como como sheet modal para primera ejecución.
//           SETTINGS-04 — rastrea valores iniciales; reinicia servidor si cambian al cerrar.
import AppKit
import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    /// Referencia al ServerManager para reiniciar el servidor tras un cambio de provider.
    var serverManager: ServerManager
    /// `true` cuando se presenta como sheet (primera ejecución): usa una altura menor para
    /// que la cabecera y los botones queden siempre dentro de la ventana que la contiene.
    var isSheet = false

    @State private var openAIKey = KeychainManager.load(account: KeychainManager.openAIKeyAccount) ?? ""
    @State private var deepLKey  = KeychainManager.load(account: KeychainManager.deepLKeyAccount)  ?? ""
    @State private var provider  = KeychainManager.load(account: KeychainManager.providerAccount)  ?? "openai"
    // PREF-03: URL base alternativa (Keychain — puede contener credenciales)
    @State private var openAIBaseURL = KeychainManager.load(account: KeychainManager.openAIBaseURLAccount) ?? ""

    @State private var saveError: String?
    @State private var saved = false
    @State private var outputFolderName: String? = OutputManager.shared.outputFolderName
    @State private var accessibilityGranted = GlobalHotkeyManager.shared.isAccessibilityGranted
    // CRASH-01: opt-in diagnóstico — persiste en UserDefaults a través de @AppStorage.
    @AppStorage(CrashReporterManager.sendReportsKey) private var sendCrashReports = false
    // SYNC-01: estado local del toggle, sincronizado con SyncManager al guardar.
    @State private var iCloudSyncEnabled = SyncManager.shared.isICloudEnabled
    @State private var syncActionError: String?
    // PREF-01: modelo OpenAI — persiste en UserDefaults.
    @AppStorage("MDTranslator.openAIModel") private var openAIModel = "gpt-4o-mini"
    // PREF-02: tono por defecto — persiste en UserDefaults.
    @AppStorage("MDTranslator.defaultTone") private var defaultTone = ""
    // EST-03: umbral de aviso de coste estimado (USD). Por defecto $0.10.
    // ServerManager lo inyecta como ESTIMATE_WARN_USD al subprocess Python.
    @AppStorage("MDTranslator.estimateWarnUSD") private var estimateWarnUSD = 0.10

    // SETTINGS-04: valores capturados en onAppear para detectar cambios que requieren
    // reinicio del servidor. @State vacío porque se llenan una sola vez al aparecer.
    @State private var initialProvider:       String = ""
    @State private var initialModel:          String = ""
    @State private var initialOpenAIBaseURL:  String = ""

    private let modelOptions: [(label: String, value: String)] = [
        ("gpt-4o-mini", "gpt-4o-mini"),
        ("gpt-4o",      "gpt-4o"),
        ("gpt-4.1",     "gpt-4.1"),
        ("o4-mini",     "o4-mini"),
    ]

    private var canSave: Bool {
        !openAIKey.trimmingCharacters(in: .whitespaces).isEmpty ||
        !deepLKey.trimmingCharacters(in: .whitespaces).isEmpty
    }

    /// Altura del formulario, limitada a la pantalla. Con un valor fijo de 880 pt la ventana
    /// no cabía en un MacBook Pro de 14" y se cortaban el texto y los botones (App Review,
    /// Guideline 4). Si no cabe entero, el formulario se desplaza.
    private var formHeight: CGFloat {
        let ideal: CGFloat = provider == "openai" ? 880 : 720
        if isSheet { return min(ideal, 460) }
        // 220 pt reservados para barra de título, cabecera, avisos, botones y margen.
        let available = (NSScreen.main?.visibleFrame.height ?? 800) - 220
        return min(ideal, max(available, 320))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {

            // MARK: Cabecera
            HStack {
                Image(systemName: "key.fill")
                    .foregroundStyle(Color.accentColor)
                Text("Configuración de API Keys")
                    .font(.headline)
                Spacer()
            }
            .padding([.horizontal, .top], 20)
            .padding(.bottom, 12)

            Divider()

            // MARK: Formulario
            Form {
                Section {
                    Picker("Proveedor activo", selection: $provider) {
                        Text("OpenAI").tag("openai")
                        Text("DeepL").tag("deepl")
                    }
                    .pickerStyle(.segmented)
                } header: {
                    Text("Proveedor de traducción")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                // PREF-01/03: opciones avanzadas OpenAI (solo visibles cuando el proveedor es openai).
                if provider == "openai" {
                    Section {
                        Picker("Modelo", selection: $openAIModel) {
                            ForEach(modelOptions, id: \.value) { opt in
                                Text(opt.label).tag(opt.value)
                            }
                        }
                        .pickerStyle(.segmented)
                        Text("gpt-4o-mini es el más rápido y económico. gpt-4o y gpt-4.1 son más precisos. o4-mini optimiza razonamiento.")
                            .font(.caption)
                            .foregroundStyle(.secondary)

                        // PREF-03: URL base alternativa (Ollama, Azure, proxy)
                        TextField("URL base", text: $openAIBaseURL,
                                  prompt: Text(verbatim: "https://api.openai.com/v1"))
                            .textContentType(.URL)
                        Text("URL base alternativa para Ollama, Azure OpenAI o cualquier proxy compatible. Se guarda en el Keychain. Vacío = API oficial de OpenAI.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    } header: {
                        Text("Configuración avanzada OpenAI")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }

                Section {
                    SecureField("Clave", text: $openAIKey, prompt: Text(verbatim: "sk-…"))
                        .textContentType(.password)
                    Text("Necesaria para el proveedor OpenAI (modelo \(openAIModel) activo).")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } header: {
                    Text("OpenAI API Key")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                Section {
                    SecureField("Clave", text: $deepLKey)
                        .textContentType(.password)
                    Text("Necesaria para el proveedor DeepL.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } header: {
                    Text("DeepL API Key")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                Section {
                    HStack {
                        if let name = outputFolderName {
                            Label(name, systemImage: "folder.fill")
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                                .truncationMode(.middle)
                        } else {
                            Text("No configurada — se usará el diálogo de guardar")
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Button("Elegir…") {
                            OutputManager.shared.chooseFolderAndSave()
                            outputFolderName = OutputManager.shared.outputFolderName
                        }
                        if outputFolderName != nil {
                            Button(role: .destructive) {
                                OutputManager.shared.clearOutputFolder()
                                outputFolderName = nil
                            } label: {
                                Image(systemName: "trash")
                            }
                            .buttonStyle(.borderless)
                        }
                    }
                    Text("Cuando hay carpeta configurada, los archivos se guardan automáticamente y se revelan en Finder.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } header: {
                    Text("Carpeta de salida")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                // PREF-02: tono de traducción por defecto.
                Section {
                    Picker("Tono por defecto", selection: $defaultTone) {
                        Text("Neutro (automático)").tag("")
                        Text("Formal").tag("formal")
                        Text("Informal").tag("informal")
                    }
                    .pickerStyle(.menu) // segmentado recortaba «Neutro (automático)»
                    Text("Se aplica como valor inicial del selector de tono en cada sesión. En DeepL, Formal y Informal se mapean a formality=more/less.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } header: {
                    Text("Tono de traducción")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                // EST-03: umbral de aviso de coste estimado.
                Section {
                    TextField("Importe en dólares", value: $estimateWarnUSD,
                              format: .number.precision(.fractionLength(2)))
                    Text("Si la estimación de coste supera este valor, la UI web muestra un aviso naranja antes de traducir. Reinicia el servidor para aplicar el cambio.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } header: {
                    Text("Umbral de aviso de coste (USD)")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

#if !APP_STORE
                // SYNC-01: sincronización de glosario y TM en iCloud Drive.
                Section {
                    Toggle("Sincronizar datos vía iCloud Drive", isOn: $iCloudSyncEnabled)
                        .onChange(of: iCloudSyncEnabled) { _, newValue in
                            applyICloudSync(enabled: newValue)
                        }
                    if let warning = SyncManager.shared.syncWarning {
                        Label(warning, systemImage: "exclamationmark.triangle.fill")
                            .font(.caption)
                            .foregroundStyle(.orange)
                    }
                    if let err = syncActionError {
                        Text(err)
                            .font(.caption)
                            .foregroundStyle(.red)
                    }
                    Text("Mueve el glosario y la memoria de traducción a iCloud Drive " +
                         "(~/Library/Mobile Documents/com~apple~CloudDocs/MDTranslator/) " +
                         "para compartirlos entre Macs. SQLite no admite escritura simultánea: " +
                         "úsalo desde un solo Mac a la vez.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } header: {
                    Text("Sincronización")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
#endif

                // CRASH-01: opt-in informes de diagnóstico anónimos.
                Section {
                    Toggle("Enviar informes de diagnóstico anónimos", isOn: $sendCrashReports)
                    Text("Si la app se cierra de forma inesperada, en el siguiente arranque se ofrecerá enviar un informe al autor. No se incluyen API keys, contenido personal ni texto traducido.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } header: {
                    Text("Privacidad")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            .formStyle(.grouped)
            .scrollIndicatorsFlash(onAppear: true)
            .frame(height: formHeight)

            // MARK: Banner Accesibilidad (hotkey ⌥⇧M)
            // Tras una actualización Sparkle, macOS revoca el permiso porque la firma cambia.
            // El usuario debe eliminar la entrada antigua y volver a añadirla.
            if !accessibilityGranted {
                HStack(spacing: 10) {
                    Image(systemName: "keyboard.badge.ellipsis")
                        .foregroundStyle(.orange)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Accesibilidad requerida para el atajo ⌥⇧M")
                            .font(.caption).bold()
                        Text("En Privacidad → Accesibilidad: elimina MDTranslator y vuelve a añadirlo. Tras una actualización esto es necesario.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    VStack(spacing: 4) {
                        Button("Abrir Ajustes") {
                            GlobalHotkeyManager.shared.openAccessibilitySettings()
                        }
                        .buttonStyle(.borderless)
                        .foregroundStyle(.orange)
                        Button("Recomprobar") {
                            accessibilityGranted = GlobalHotkeyManager.shared.isAccessibilityGranted
                            if accessibilityGranted { GlobalHotkeyManager.shared.register() }
                        }
                        .buttonStyle(.borderless)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 10)
                .background(Color.orange.opacity(0.08))
                // Polling automático cada 2 s mientras el banner está visible.
                .task {
                    while !accessibilityGranted {
                        try? await Task.sleep(for: .seconds(2))
                        await MainActor.run {
                            accessibilityGranted = GlobalHotkeyManager.shared.isAccessibilityGranted
                            if accessibilityGranted { GlobalHotkeyManager.shared.register() }
                        }
                    }
                }
            }

            // MARK: Mensaje de error
            if let err = saveError {
                Text(err)
                    .font(.caption)
                    .foregroundStyle(.red)
                    .padding(.horizontal, 20)
            }

            Divider()

            // MARK: Botones
            HStack {
                Button("Cancelar") {
                    dismiss()
                }
                .keyboardShortcut(.escape)

                Spacer()

                Button("Guardar") {
                    saveKeys()
                }
                .buttonStyle(.borderedProminent)
                .disabled(!canSave)
                .keyboardShortcut(.return)
            }
            .padding(20)
        }
        .frame(width: 520)
        .onAppear {
            accessibilityGranted = GlobalHotkeyManager.shared.isAccessibilityGranted
            // SETTINGS-04: snapshot de valores que afectan al servidor, para detectar
            // cambios al cerrar sin haber pulsado "Guardar".
            initialProvider      = KeychainManager.load(account: KeychainManager.providerAccount) ?? "openai"
            initialModel         = UserDefaults.standard.string(forKey: "MDTranslator.openAIModel") ?? "gpt-4o-mini"
            initialOpenAIBaseURL = KeychainManager.load(account: KeychainManager.openAIBaseURLAccount) ?? ""
        }
        .alert("Keys guardadas", isPresented: $saved) {
            Button("OK") { dismiss() }
        } message: {
            Text("Las API keys se han guardado en el Keychain. El servidor se reinicia automáticamente con la nueva configuración.")
        }
        // SETTINGS-04: si el usuario cierra la ventana sin guardar pero cambió una
        // preferencia que afecta al servidor (provider, modelo, URL base), reiniciar.
        .onDisappear {
            let currentProvider = KeychainManager.load(account: KeychainManager.providerAccount) ?? "openai"
            let currentModel    = UserDefaults.standard.string(forKey: "MDTranslator.openAIModel") ?? "gpt-4o-mini"
            let currentBaseURL  = KeychainManager.load(account: KeychainManager.openAIBaseURLAccount) ?? ""
            let serverPrefsChanged = currentProvider != initialProvider
                || currentModel != initialModel
                || currentBaseURL != initialOpenAIBaseURL
            if serverPrefsChanged {
                NotificationCenter.default.post(name: .settingsSaved, object: nil)
            }
        }
    }

    // MARK: - iCloud sync

    /// Aplica el cambio de preferencia de iCloud sync y reinicia el servidor.
    private func applyICloudSync(enabled: Bool) {
        syncActionError = nil
        let sync = SyncManager.shared
        let error: String?
        if enabled {
            error = sync.enableICloudSync()
        } else {
            error = sync.disableICloudSync()
        }
        if let err = error {
            syncActionError = err
            // Revertir el toggle si la operación falló
            iCloudSyncEnabled = !enabled
            return
        }
        // El servidor necesita reiniciarse para que las nuevas env vars surtan efecto.
        serverManager.stop()
        Task { await serverManager.start() }
    }

    // MARK: - Guardar en Keychain

    private func saveKeys() {
        saveError = nil
        do {
            try KeychainManager.save(account: KeychainManager.openAIKeyAccount,
                                     value: openAIKey.trimmingCharacters(in: .whitespaces))
            try KeychainManager.save(account: KeychainManager.deepLKeyAccount,
                                     value: deepLKey.trimmingCharacters(in: .whitespaces))
            try KeychainManager.save(account: KeychainManager.providerAccount,
                                     value: provider)
            // PREF-03: guardar URL base alternativa en Keychain.
            try KeychainManager.save(account: KeychainManager.openAIBaseURLAccount,
                                     value: openAIBaseURL.trimmingCharacters(in: .whitespaces))
            // PREF-01/02: modelo y tono se persisten automáticamente vía @AppStorage.
            // Notificar a SplashView (primera ejecución) que ya hay keys disponibles.
            NotificationCenter.default.post(name: .settingsSaved, object: nil)
            saved = true
        } catch {
            saveError = error.localizedDescription
        }
    }
}

#Preview {
    SettingsView(serverManager: ServerManager())
}
