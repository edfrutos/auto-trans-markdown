// MDTranslatorApp.swift — Punto de entrada de la app macOS.
// Conecta ServerManager con AppDelegate, gestiona la ventana principal y
// los menús nativos. Phase 10: WKWebView + Commands + SettingsView.
// Phase 11: reinicio automático del servidor al cambiar API keys + menu bar icon.
// Phase 13: DROP-01 — onDrop de archivos .md sobre la ventana.
// Phase 14: HOTKEY-01 — hotkey global ⌥⇧M para activar la app (requiere Accesibilidad).
// Phase 18: showBatchSheet + .sheet(BatchSheet) + .onReceive(.openBatchSheet) (SSE batch nativo).
// Phase 19: ASSOC-02 — consumir delegate.pendingURLs al pasar a .running.
// Phase 22: SPARK-02 — activate() UpdateManager al arrancar para comprobaciones automáticas.
//           SPARK-03 — badge en menú bar cuando hay actualización disponible.
//           SPARK-04 — detectar just-updated y abrir Settings si AX fue revocado.
// Phase 29: SETTINGS-01 — Settings scene nativa (⌘,); sheet queda solo para primera ejecución.
import AppKit
import SwiftUI
import UniformTypeIdentifiers

@main
struct MDTranslatorApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var delegate
    @State private var serverManager  = ServerManager()
    @State private var showSettings   = false
    @State private var showBatchSheet = false
    @State private var isDropTargeted = false   // resalta la ventana durante el arrastre
    /// SPARK-03: true cuando Sparkle encuentra una versión nueva en el appcast.
    @State private var sparkleUpdateAvailable = false

    /// Primera ejecución (sin claves): la ventana de arranque se abre más grande para que la
    /// sheet de Configuración quepa entera dentro de ella.
    @State private var needsSetup = !KeychainManager.hasAnyKey

    private var splashWidth: CGFloat  { needsSetup ? 640 : 400 }
    private var splashHeight: CGFloat { needsSetup ? 640 : 220 }

    // Dimensiones de ventana según estado del servidor.
    private var windowWidth: CGFloat  { serverManager.state == .running ? 1_100 : splashWidth }
    private var windowHeight: CGFloat { serverManager.state == .running ? 720   : splashHeight }

    var body: some Scene {
        // Compartir serverManager con AppDelegate y ServiceHandler.
        let _ = (delegate.serverManager = serverManager)
        let _ = (ServiceHandler.shared.serverManager = serverManager)

        // SERVICES-01 (respaldo): garantizar que servicesProvider quede registrado una vez.
        // Usa flag estático para que sea inmune a re-evaluaciones de body y a que SwiftUI
        // inicialice NSApp.servicesProvider internamente (lo que rompería el guard == nil).
        let _ = {
            struct Once { static var done = false }
            guard !Once.done else { return }
            Once.done = true
            NSApp.servicesProvider = ServiceHandler.shared
            NSUpdateDynamicServices()
            NSLog("[App] servicesProvider = ServiceHandler.shared (body respaldo)")
        }()

        // Solicitar permiso de notificaciones al primer arranque (macOS recuerda la decisión).
        let _ = { NotificationManager.shared.requestPermission() }()

        // SYNC-01: comprobar conflictos SQLite iCloud al arrancar (aviso en SettingsView).
        let _ = { SyncManager.shared.onAppLaunch() }()

        // SPARK-02: activar UpdateManager para que SUEnableAutomaticChecks (Info.plist)
        // arranque las comprobaciones periódicas de Sparkle desde el primer arranque.
#if !APP_STORE
        let _ = { UpdateManager.shared.activate() }()
#endif

        // SPARK-04: detectar "just-updated" comparando CFBundleVersion con el último
        // arranque. Si el build cambió y AX ya no está concedido (macOS revoca el permiso
        // cuando cambia la firma), abrir automáticamente SettingsView para que el usuario
        // vea el banner de Accesibilidad y pueda re-conceder el permiso.
        let _ = {
            struct Once { static var done = false }
            guard !Once.done else { return }
            Once.done = true

            let currentBuild = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? ""
            let lastBuild = UserDefaults.standard.string(forKey: "MDTranslator.lastBuildVersion") ?? ""
            UserDefaults.standard.set(currentBuild, forKey: "MDTranslator.lastBuildVersion")

            // Si el build cambió (primera ejecución tras una actualización Sparkle)
            // y el permiso de Accesibilidad ya no está concedido, mostrar Settings.
            if !lastBuild.isEmpty && lastBuild != currentBuild
                && !GlobalHotkeyManager.shared.isAccessibilityGranted {
                // DispatchQueue.main.async garantiza que los .onReceive ya están suscritos.
                DispatchQueue.main.async {
                    NotificationCenter.default.post(name: .openSettings, object: nil)
                }
            }
        }()

        // Hotkey global ⌥⇧M: registrado en AppDelegate.applicationDidFinishLaunching (HOTKEY-01).

        // WindowGroup(id:) garantiza que macOS persiste el frame de la ventana entre reinicios.
        WindowGroup(id: "main") {
            Group {
                if serverManager.state == .running {
                    WebView(url: URL(string: "http://127.0.0.1:\(serverManager.serverPort)")!)
                        // Tamaño flexible: la web ocupa toda la ventana al redimensionarla o en
                        // pantalla completa (con un tamaño fijo quedaba centrada con márgenes vacíos).
                        .frame(minWidth: 900, idealWidth: windowWidth, maxWidth: .infinity,
                               minHeight: 600, idealHeight: windowHeight, maxHeight: .infinity)
                        // Al pasar del arranque a la interfaz la ventana crece: que no se salga.
                        .background(WindowFitter(preferredSize: CGSize(width: 1_100, height: 720),
                                                 minimumSize: CGSize(width: 900, height: 600)))
                        // DROP-01: acepta .md arrastrados directamente sobre la ventana
                        .onDrop(of: [UTType.fileURL], isTargeted: $isDropTargeted) { providers in
                            handleFileDrop(providers: providers)
                        }
                        // Borde de acento visible mientras se arrastra un archivo
                        .overlay(
                            RoundedRectangle(cornerRadius: 4)
                                .stroke(Color.accentColor, lineWidth: isDropTargeted ? 3 : 0)
                                .animation(.easeInOut(duration: 0.15), value: isDropTargeted)
                        )
                } else {
                    SplashView(serverManager: serverManager)
                        .frame(width: splashWidth, height: splashHeight)
                }
            }
            .animation(.easeInOut(duration: 0.3), value: serverManager.state == .running)
            // Sheet de configuración — solo para primera ejecución (sin API keys en Keychain)
            // y para SPARK-04 (post-update + AX revocado). ⌘, usa la Settings scene nativa.
            .sheet(isPresented: $showSettings) {
                SettingsView(serverManager: serverManager, isSheet: true)
            }
            // Sheet de lote SSE — se activa desde AppDelegate (drag Dock) o Commands (⌘⇧B).
            .sheet(isPresented: $showBatchSheet) {
                BatchSheet(isPresented: $showBatchSheet,
                           manager: BatchJobManager.shared,
                           serverManager: serverManager)
            }
            // Escuchar notificación de apertura de settings desde Commands.swift.
            .onReceive(
                NotificationCenter.default.publisher(for: .openSettings)
            ) { _ in
                showSettings = true
            }
            // Escuchar notificación de apertura de la sheet de lote (Phase 18).
            // BatchJobManager.shared.prepareWith(urls:) ya habrá sido llamado por el emisor
            // (AppDelegate.openBatchSheet o Commands.openBatchFiles).
            // Si isRunning, la sheet abre directamente en estado de progreso (D-04).
            .onReceive(
                NotificationCenter.default.publisher(for: .openBatchSheet)
            ) { _ in
                showBatchSheet = true
            }
            // HOTKEY-01: ⌥⇧M — activar ventana desde cualquier app.
            .onReceive(
                NotificationCenter.default.publisher(for: .globalHotkeyActivate)
            ) { _ in
                NSApp.activate(ignoringOtherApps: true)
                NSApp.windows.first(where: { $0.isVisible || !$0.isMiniaturized })?.makeKeyAndOrderFront(nil)
            }
            // HOTKEY-01: re-intentar registrar el hotkey cuando la app vuelve al primer plano.
            // register() es idempotente: si AX acaba de concederse (y globalMonitor == nil),
            // añade el monitor global en ese momento. Si ya estaba registrado, es no-op.
            .onReceive(
                NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)
            ) { _ in
                GlobalHotkeyManager.shared.register()
            }
            // ASSOC-02: consumir URLs encoladas durante el arranque en frío.
            // Se dispara cuando serverManager.state cambia a .running (health check OK).
            .onChange(of: serverManager.state) { _, newState in
                guard newState == .running else { return }
                let queued = delegate.pendingURLs
                guard !queued.isEmpty else { return }
                delegate.pendingURLs = []
                delegate.dispatchURLs(queued)
            }
            // Reiniciar el servidor cuando el usuario guarda nuevas API keys en medio de sesión.
            .onReceive(
                NotificationCenter.default.publisher(for: .settingsSaved)
            ) { _ in
                guard serverManager.state == .running else { return }
                Task {
                    serverManager.stop()
                    try? await Task.sleep(nanoseconds: 1_200_000_000)
                    await serverManager.start()
                }
            }
            // SPARK-03: marcar updateAvailable para el badge del menú bar.
#if !APP_STORE
            .onReceive(
                NotificationCenter.default.publisher(for: .sparkleUpdateAvailable)
            ) { _ in
                sparkleUpdateAvailable = true
            }
#endif
        }
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: windowWidth, height: windowHeight)
        .commands {
            AppCommands(serverPort: serverManager.serverPort)
        }

        // MARK: Menu bar icon (Phase 11)
        // SPARK-03: cuando sparkleUpdateAvailable es true, se añade un punto naranja junto
        // al icono para indicar al usuario que hay una actualización disponible.
        MenuBarExtra {
            MenuBarView(serverManager: serverManager)
        } label: {
            HStack(spacing: 2) {
                Image(systemName: "translate")
#if !APP_STORE
                if sparkleUpdateAvailable {
                    Circle()
                        .fill(Color.orange)
                        .frame(width: 5, height: 5)
                }
#endif
            }
        }
        .menuBarExtraStyle(.menu)

        // MARK: Settings scene nativa (Phase 29 — SETTINGS-01)
        // SwiftUI añade automáticamente "Settings…" (⌘,) al menú de la app.
        // La ventana es no-modal, recuerda su posición (SETTINGS-03) y coexiste
        // con la ventana principal (SETTINGS-02).
        Settings {
            SettingsView(serverManager: serverManager)
        }
    }

    // MARK: - DROP-01: manejo de archivos arrastrados sobre la ventana

    /// Procesa los providers de un drop de URLs sobre la ventana activa.
    /// Un archivo → editor; varios → misma lógica batch que el Dock (vía AppDelegate).
    @discardableResult
    private func handleFileDrop(providers: [NSItemProvider]) -> Bool {
        var markdownURLs: [URL] = []
        let group = DispatchGroup()

        for provider in providers {
            guard provider.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier) else { continue }
            group.enter()
            provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { item, _ in
                defer { group.leave() }
                guard let data = item as? Data,
                      let url  = URL(dataRepresentation: data, relativeTo: nil),
                      url.pathExtension.lowercased() == "md" else { return }
                DispatchQueue.main.sync { markdownURLs.append(url) }
            }
        }

        group.notify(queue: .main) {
            guard !markdownURLs.isEmpty else { return }
            // Reutilizar la misma lógica que AppDelegate (recientes + editor/batch)
            NSApp.delegate?.application?(NSApp, open: markdownURLs)
        }
        return !providers.isEmpty
    }
}

// MARK: - Ajuste de la ventana a la pantalla

/// Coloca la ventana dentro del área visible de la pantalla cuando aparece la interfaz web.
/// Solo actúa si la ventana es menor que el mínimo (viene del arranque) o se sale de la
/// pantalla; si ya cabe, respeta el tamaño y la posición que dejó el usuario.
private struct WindowFitter: NSViewRepresentable {
    let preferredSize: CGSize
    let minimumSize: CGSize

    func makeNSView(context: Context) -> FitterView {
        let view = FitterView()
        view.preferredSize = preferredSize
        view.minimumSize = minimumSize
        return view
    }

    func updateNSView(_ nsView: FitterView, context: Context) {}

    final class FitterView: NSView {
        var preferredSize: CGSize = .zero
        var minimumSize: CGSize = .zero

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            // Fuera del ciclo de layout actual: cambiar el frame dentro de él no es seguro.
            DispatchQueue.main.async { [weak self] in self?.fitWindow() }
        }

        private func fitWindow() {
            guard let window, !window.styleMask.contains(.fullScreen),
                  let visible = (window.screen ?? NSScreen.main)?.visibleFrame else { return }

            let frame = window.frame
            let tooSmall = frame.width < minimumSize.width || frame.height < minimumSize.height
            guard tooSmall || !visible.contains(frame) else { return }

            let base = tooSmall ? preferredSize : frame.size
            let width = min(base.width, visible.width)
            let height = min(base.height, visible.height)
            window.setFrame(CGRect(x: visible.midX - width / 2,
                                   y: visible.midY - height / 2,
                                   width: width, height: height),
                            display: true)
        }
    }
}
