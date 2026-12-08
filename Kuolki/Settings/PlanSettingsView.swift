import SwiftUI
import StoreKit
import PhotosUI
import UIKit

// MARK: - Plan and payments

struct PlanSettings: View {
    @Environment(AppStore.self) private var store
    @Environment(AuthService.self) private var auth
    @State private var showCheckout = false

    var body: some View {
        let usage = store.usage
        let plan = store.prefs.plan
        SettingsPage(title: "Plan y pagos") {
            // The plan you have now
            SettingsGroup {
                HStack(alignment: .center, spacing: 14) {
                    Image(systemName: plan.isFree ? "bolt" : "sparkles")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 46, height: 46)
                        .background(Palette.accentGradient, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Plan \(store.planLabel.lowercased())")
                            .font(.k(.headline))
                            .foregroundStyle(Palette.ink)
                        Text(plan.isFree ? "Modo rápido con un límite por sesión y por semana" : priceLine(plan, annual: store.isAnnual))
                            .font(.k(.subheadline))
                            .foregroundStyle(Palette.ink3)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 8)
                    StatusChip(text: "Activo", level: .good)
                }
                .padding(18)
                if !plan.isFree {
                    SheetDivider(inset: 18)
                    ValueRow(icon: "calendar", title: "Pagado hasta", value: Fmt.day(store.paidUntil))
                }
            }

            SettingsGroup(header: "Tu uso", footer: "Una sola medida de uso para todo tu plan: el chat, las imágenes, la edición de video con Lithium 1.1 Pro y Kuolki Dev comparten la misma barra de sesión (5 horas) y semana en Kuolki. El modo rápido consume mucho menos uso y sigue disponible aunque llenes la sesión.") {
                VStack(alignment: .leading, spacing: 16) {
                    PercentMeter(title: "Sesión actual · 5 horas", percent: store.sessionPercent,
                                 detail: (usage.sessionUSD ?? 0) > 0 ? "Se recarga \(Fmt.relative(usage.sessionResetAt ?? Date()))" : "Empieza con tu primer mensaje")
                    PercentMeter(title: "Esta semana", percent: store.weekPercent,
                                 detail: "Se recarga \(Fmt.relative(usage.weekResetAt))")
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 14)
                if let images = usage.weekImages, images > 0 {
                    SheetDivider(inset: 18)
                    ValueRow(icon: "photo", title: "Imágenes esta semana", value: "\(images)")
                }
            }

            SettingsGroup(header: "Cambiar o renovar", footer: "Precios con IVA incluido. Pagando el año te ahorras hasta 2 meses. \(plan.research).") {
                PillSegments(options: [false, true], name: { $0 ? "Anual" : "Mensual" },
                             selection: Binding(get: { store.prefs.annual ?? false }, set: { store.prefs.annual = $0 }),
                             label: "Cómo pagar")
                ForEach(PlanKind.allCases) { option in
                    SheetDivider(inset: 18)
                    Button {
                        withAnimation(.easeInOut(duration: 0.18)) { store.prefs.plan = option }
                    } label: {
                        PlanChoiceRow(plan: option, annual: store.prefs.annual ?? false,
                                      admin: store.admin, selected: option == plan)
                            .padding(.horizontal, 18)
                            .padding(.vertical, 8)
                            .background(option == plan ? Palette.sunk.opacity(0.6) : Color.clear)
                    }
                    .buttonStyle(.plain)
                }
            }

            if plan.needsStudentCheck {
                StudentSection()
            }
            if plan.isTeam {
                TeamSection()
            }

            if !plan.isFree {
                VStack(alignment: .leading, spacing: 8) {
                    BigButton(title: "Pagar \(Fmt.money(store.planPrice))", icon: "creditcard", enabled: store.canPay) {
                        showCheckout = true
                    }
                    Text(payNote(plan))
                        .font(.k(.footnote))
                        .foregroundStyle(Palette.ink3)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal, 18)
                }
                .padding(.top, 24)
            }

            SettingsGroup(header: "Historial de pagos") {
                if myPayments.isEmpty {
                    NoteRow(icon: "doc.text", text: "Todavía no hay pagos.")
                }
                ForEach(Array(myPayments.enumerated()), id: \.element.id) { index, payment in
                    if index > 0 { SheetDivider(inset: 18) }
                    HStack(spacing: 10) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(payment.amount)
                                .font(.k(.body))
                                .foregroundStyle(Palette.ink)
                            Text("\(Fmt.day(payment.date)) · \(payment.plan.name)\(payment.annual == true ? " anual" : "") · \(payment.method)")
                                .font(.k(.caption))
                                .foregroundStyle(Palette.ink3)
                        }
                        Spacer(minLength: 8)
                        StatusChip(text: payment.status.label, level: payment.status.level)
                    }
                    .padding(.horizontal, 18)
                    .padding(.vertical, 12)
                    .accessibilityElement(children: .combine)
                }
            }
        }
        .sheet(isPresented: $showCheckout) {
            CheckoutSheet()
        }
    }

    private var myPayments: [Payment] {
        let email = auth.session?.email ?? ""
        return store.payments.filter { $0.email == email }.sorted { $0.date > $1.date }
    }

    private func priceLine(_ plan: PlanKind, annual: Bool) -> String {
        let total = plan.price(annual: annual, admin: store.admin)
        return annual && plan.hasAnnual ? "\(Fmt.money(total)) al año" : "\(Fmt.money(total)) \(plan.unit)"
    }

    private func payNote(_ plan: PlanKind) -> String {
        if !store.canPay { return "Primero verifica que estudias. Lo revisamos en menos de 48 horas." }
        if plan.isTeam { return "En la web, con Pago Móvil, transferencia, USDT, USDC o tarjeta. Un solo pago y factura a nombre de tu empresa." }
        return store.showsWebPay ? "Con tu cuenta de Apple, o en la web con Pago Móvil, USDT, USDC o tarjeta." : "Con tu cuenta de Apple."
    }
}

/// The big button of a page: «Pagar $12».
struct BigButton: View {
    let title: String
    var icon: String? = nil
    var enabled = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if let icon { Image(systemName: icon) }
                Text(title)
            }
            .font(.k(.headline))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 54)
            .background {
                if enabled {
                    Capsule().fill(Palette.accentGradient)
                } else {
                    Capsule().fill(Palette.ink3)
                }
            }
        }
        .buttonStyle(PressScale())
        .disabled(!enabled)
    }
}

/// One plan to pick: name, price and what it is for.
struct PlanChoiceRow: View {
    let plan: PlanKind
    let annual: Bool
    let admin: AdminConfig
    let selected: Bool

    var body: some View {
        let yearly = annual && plan.hasAnnual
        let total = plan.price(annual: yearly, admin: admin)
        HStack(alignment: .center, spacing: 12) {
            Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                .font(.system(size: 21))
                .foregroundStyle(selected ? Palette.accent : Palette.ink3)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text(plan.name)
                    .font(.k(.body).weight(.semibold))
                    .foregroundStyle(Palette.ink)
                Text(detail(yearly: yearly, total: total))
                    .font(.k(.caption))
                    .foregroundStyle(Palette.ink3)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 8)
            Text(Fmt.money(yearly ? total / 12 : total))
                .font(.k(.title3).weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(Palette.ink)
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func detail(yearly: Bool, total: Double) -> String {
        switch plan {
        case .gratis: return "Solo modo rápido"
        case .semanal: return annual ? "Solo se paga por semana" : "Por semana"
        case .estudiante: return yearly ? "Al mes · \(Fmt.money(total)) al año · con verificación" : "Al mes · con verificación"
        case .negocios: return yearly ? "Por persona al mes · \(Fmt.money(total)) al año" : "Por persona al mes · desde 2"
        default: return yearly ? "Al mes · \(Fmt.money(total)) al año" : "Al mes"
        }
    }
}

// MARK: - Students and teams

/// Proof of studying for the Estudiantes plan: where you study, a student email or a photo of the card.
struct StudentSection: View {
    @Environment(AppStore.self) private var store
    @State private var institution = ""
    @State private var email = ""
    @State private var photo: PhotosPickerItem?
    @State private var photoName = ""

    var body: some View {
        let check = store.prefs.student
        let canSend = check == nil || check?.status == .rechazado || (check?.status == .verificado && check?.isValid == false)
        SettingsGroup(header: "Verificación de estudiante",
                      footer: "Para estudiantes de universidad, institutos y bachillerato. Se renueva cada año. Si tienes entre 13 y 17 años, el pago lo hace o autoriza tu representante. El documento solo lo ve el equipo de Kuolki y se borra al terminar.") {
            HStack {
                RowLabel(icon: "graduationcap", title: "Estado")
                Spacer(minLength: 8)
                StatusChip(text: statusText(check), level: check?.isValid == true ? .good : check?.status == .rechazado ? .bad : .warn)
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 13)
            if let note = check?.note, check?.status == .rechazado {
                SheetDivider(inset: 18)
                NoteRow(text: note)
            }
            if canSend {
                SheetDivider(inset: 18)
                FieldRow {
                    TextField("Universidad, instituto o liceo", text: $institution)
                        .textContentType(.organizationName)
                }
                SheetDivider(inset: 18)
                FieldRow {
                    TextField("Correo de estudiante (si tienes)", text: $email)
                        .keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }
                SheetDivider(inset: 18)
                PhotosPicker(selection: $photo, matching: .images) {
                    HStack {
                        RowLabel(icon: "person.text.rectangle", title: photoName.isEmpty ? "Foto del carnet o la constancia" : photoName)
                        Spacer()
                    }
                    .padding(.horizontal, 18)
                    .padding(.vertical, 15)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .onChange(of: photo) { _, item in
                    photoName = item == nil ? "" : "Foto lista para enviar"
                }
                SheetDivider(inset: 18)
                ActionRow(icon: "paperplane", title: "Enviar para verificar") { send() }
            }
        }
    }

    private func statusText(_ check: StudentCheck?) -> String {
        guard let check else { return "Sin verificar" }
        switch check.status {
        case .revision: return "En revisión"
        case .verificado: return check.isValid ? "Verificado hasta el \(Fmt.day(check.until ?? Date()))" : "Vencido"
        case .rechazado: return "No se pudo verificar"
        }
    }

    private func send() {
        let place = institution.trimmingCharacters(in: .whitespaces)
        let mail = email.trimmingCharacters(in: .whitespaces).lowercased()
        guard place.count >= 2 else { store.show("Escribe dónde estudias."); return }
        let domain = mail.split(separator: "@").last.map(String.init) ?? ""
        let schoolMail = domain.hasSuffix(".edu") || domain.contains(".edu.")
        guard photo != nil || schoolMail else {
            store.show("Sube una foto de tu carnet o constancia, o usa un correo de tu universidad (.edu).")
            return
        }
        store.sendStudentCheck(institution: place, email: mail, proof: photo != nil ? "Foto del carnet" : "")
    }
}

/// The team for the Negocios plan: how many people, the company for the invoice, and invitations.
struct TeamSection: View {
    @Environment(AppStore.self) private var store
    @Environment(AuthService.self) private var auth
    @State private var invite = ""

    var body: some View {
        let team = store.prefs.team ?? Team()
        let unit = PlanKind.negocios.price(annual: store.isAnnual, admin: store.admin)
        SettingsGroup(header: "Tu equipo",
                      footer: "Desde 2 personas; cada una con 1,5 veces el uso del Mensual y su propia cuenta. Los proyectos que compartan los ve todo el equipo. Un solo pago, con factura a nombre de tu empresa.") {
            Stepper(value: Binding(get: { store.seats },
                                   set: { value in edit { $0.seats = max(2, max(value, $0.members.count + 1)) } }),
                    in: 2...500) {
                RowLabel(icon: "person.2", title: "\(store.seats) personas",
                         detail: "\(store.seats) × \(Fmt.money(unit)) = \(Fmt.money(unit * Double(store.seats))) \(store.isAnnual ? "al año" : "al mes")")
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            SheetDivider(inset: 18)
            FieldRow {
                TextField("Empresa o negocio", text: Binding(get: { team.name }, set: { value in edit { $0.name = value } }))
                    .textContentType(.organizationName)
            }
            SheetDivider(inset: 18)
            FieldRow {
                TextField("RIF (J-12345678-9)", text: Binding(get: { team.rif }, set: { value in edit { $0.rif = value.uppercased() } }))
                    .textInputAutocapitalization(.characters)
                    .autocorrectionDisabled()
            }
            SheetDivider(inset: 18)
            ValueRow(icon: "person.crop.circle", title: auth.session?.email ?? "Tú", value: "Administra")
            ForEach(team.members, id: \.self) { member in
                SheetDivider()
                HStack(spacing: 10) {
                    RowLabel(icon: "envelope", title: member, detail: "Invitación enviada")
                    Spacer(minLength: 8)
                    Button {
                        edit { $0.members.removeAll { $0 == member } }
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 18))
                            .foregroundStyle(Palette.ink3)
                            .frame(width: 36, height: 36)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Quitar a \(member)")
                }
                .padding(.leading, 18)
                .padding(.trailing, 8)
                .padding(.vertical, 6)
            }
            if team.members.count + 1 < store.seats {
                SheetDivider(inset: 18)
                HStack(spacing: 10) {
                    TextField("correo@tuempresa.com", text: $invite)
                        .font(.k(.body))
                        .keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    RowButton(title: "Invitar", prominent: invite.contains("@")) { sendInvite() }
                        .disabled(!invite.contains("@"))
                }
                .padding(.leading, 18)
                .padding(.trailing, 12)
                .padding(.vertical, 10)
            }
        }
    }

    private func edit(_ change: (inout Team) -> Void) {
        var team = store.prefs.team ?? Team()
        change(&team)
        store.prefs.team = team
    }

    private func sendInvite() {
        let email = invite.trimmingCharacters(in: .whitespaces).lowercased()
        let team = store.prefs.team ?? Team()
        guard email.contains("@"), email.contains(".") else { store.show("Escribe un correo válido."); return }
        guard !team.members.contains(email), email != auth.session?.email else { store.show("Esa persona ya está en el equipo."); return }
        edit { $0.members.append(email) }
        invite = ""
        store.show("Invitación enviada a \(email).")
    }
}

// MARK: - Founder points

struct PointsSettings: View {
    @Environment(AppStore.self) private var store

    var body: some View {
        SettingsPage(title: "Puntos de fundador") {
            SettingsGroup {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Tus puntos")
                        .font(.k(.subheadline))
                        .foregroundStyle(Palette.ink3)
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Image(systemName: "star.fill")
                            .foregroundStyle(Palette.yellow)
                        Text(Fmt.int(store.points))
                            .font(.system(size: 40, weight: .semibold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(Palette.ink)
                    }
                    Text("Ganas 300 puntos por cada mes activo y 250 por cada amigo que se suscriba con tu código. Los puntos no son dinero ni una inversión.")
                        .font(.k(.footnote))
                        .foregroundStyle(Palette.ink3)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(18)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityElement(children: .combine)
            }

            SettingsGroup(header: "Tu código para invitar") {
                HStack {
                    Text(store.referralCode)
                        .font(.body.monospaced())
                        .foregroundStyle(Palette.ink)
                    Spacer()
                    RowButton(title: "Copiar") {
                        UIPasteboard.general.string = store.referralCode
                        store.show("Código copiado")
                    }
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 10)
                SheetDivider(inset: 18)
                ShareLink(item: "Prueba Kuolki, una IA en español a precio justo. Usa mi código \(store.referralCode).") {
                    HStack {
                        RowLabel(icon: "square.and.arrow.up", title: "Compartir invitación")
                        Spacer()
                    }
                    .padding(.horizontal, 18)
                    .padding(.vertical, 15)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }

            SettingsGroup(header: "Historial") {
                ForEach(Array(store.pointsHistory.enumerated()), id: \.element.id) { index, entry in
                    if index > 0 { SheetDivider(inset: 18) }
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(entry.reason)
                                .font(.k(.body))
                                .foregroundStyle(Palette.ink)
                            Text(entry.month)
                                .font(.k(.caption))
                                .foregroundStyle(Palette.ink3)
                        }
                        Spacer()
                        Text("+\(Fmt.int(entry.points))")
                            .font(.k(.body))
                            .monospacedDigit()
                            .foregroundStyle(Palette.yellowText)
                    }
                    .padding(.horizontal, 18)
                    .padding(.vertical, 12)
                }
            }
        }
    }
}

// MARK: - Choose how to pay

/// Pay the chosen plan with Apple (App Store subscription) or on the web
/// (Pago Móvil, USDT, USDC or card), which opens in Safari with this account.
struct CheckoutSheet: View {
    @Environment(AppStore.self) private var store
    @Environment(Purchases.self) private var purchases
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.purchase) private var purchase

    var body: some View {
        let plan = store.prefs.plan
        let annual = store.isAnnual
        NavigationStack {
            SettingsPage(title: "Elige cómo pagar") {
                SettingsGroup {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Plan \(store.planLabel.lowercased())")
                            .font(.k(.headline))
                            .foregroundStyle(Palette.ink)
                        Text(Fmt.money(store.planPrice))
                            .font(.system(size: 34, weight: .semibold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(Palette.ink)
                        Text("\(annual ? "al año" : plan.unit) · IVA incluido")
                            .font(.k(.subheadline))
                            .foregroundStyle(Palette.ink3)
                    }
                    .padding(18)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityElement(children: .combine)
                }

                if plan.productID(annual: annual) != nil {
                    SettingsGroup(footer: "Se cobra a tu cuenta de Apple y se renueva sola. La cancelas cuando quieras en Ajustes del iPhone › tu nombre › Suscripciones.") {
                        Button {
                            Task { await payWithApple(plan, annual: annual) }
                        } label: {
                            HStack(spacing: 10) {
                                RowLabel(icon: "apple.logo", title: "Pagar con Apple", detail: "Suscripción de la App Store")
                                Spacer(minLength: 8)
                                if purchases.busy {
                                    ProgressView()
                                } else if let price = purchases.displayPrice(plan, annual: annual) {
                                    Text(price)
                                        .font(.k(.body).weight(.semibold))
                                        .monospacedDigit()
                                        .foregroundStyle(Palette.ink)
                                }
                            }
                            .padding(.horizontal, 18)
                            .padding(.vertical, 14)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .disabled(purchases.busy)
                    }
                }

                if store.showsWebPay || plan.productID(annual: annual) == nil {
                    SettingsGroup(footer: "Se abre Kuolki en Safari con tu cuenta y este plan. Pago Móvil en bolívares a la tasa oficial del euro del BCV. Tu plan se activa cuando confirmamos el pago.") {
                        Button {
                            if let url = store.webPayURL(plan: plan, annual: annual) {
                                openURL(url)
                                dismiss()
                            } else {
                                store.show("Falta la dirección de la app web en Administración.")
                            }
                        } label: {
                            HStack(spacing: 10) {
                                RowLabel(icon: "safari", title: "Pagar en la web", detail: "Pago Móvil, USDT, USDC o tarjeta")
                                Spacer(minLength: 8)
                                Image(systemName: "arrow.up.right")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundStyle(Palette.ink3)
                                    .accessibilityHidden(true)
                            }
                            .padding(.horizontal, 18)
                            .padding(.vertical, 14)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }

                SettingsGroup {
                    ActionRow(icon: "arrow.clockwise", title: "Restaurar compras de Apple") {
                        Task { await purchases.restore() }
                    }
                    .disabled(purchases.busy)
                }
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    SheetClose { dismiss() }
                }
            }
            .task { await purchases.load() }
            .onChange(of: purchases.message) { _, text in
                if let text {
                    store.show(text)
                    purchases.message = nil
                }
            }
        }
    }

    private func payWithApple(_ plan: PlanKind, annual: Bool) async {
        if await purchases.buy(plan, annual: annual, account: store.appAccountToken, using: purchase) {
            store.show("Listo: tu plan \(store.planLabel.lowercased()) quedó activo.")
            dismiss()
        }
    }
}
