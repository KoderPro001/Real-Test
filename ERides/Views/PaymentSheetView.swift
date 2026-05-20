import SwiftUI
import PassKit

struct PaymentSheetView: View {
    @EnvironmentObject var paymentManager: PaymentManager
    @Environment(\.dismiss) var dismiss

    let amount: Double
    let summary: String
    let onComplete: (Bool) -> Void

    @State private var showAddCard: Bool = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                header
                methodList
                Spacer()
                payButton
            }
            .padding()
            .navigationTitle("Pay")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        onComplete(false)
                    }
                }
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        showAddCard = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                    }
                }
            }
            .sheet(isPresented: $showAddCard) {
                AddCardView()
                    .presentationDetents([.medium])
            }
            .alert("Payment Error", isPresented: Binding(
                get: { paymentManager.errorMessage != nil },
                set: { if !$0 { paymentManager.errorMessage = nil } }
            )) {
                Button("OK", role: .cancel) {
                    paymentManager.errorMessage = nil
                }
            } message: {
                Text(paymentManager.errorMessage ?? "")
            }
        }
    }

    private var header: some View {
        VStack(spacing: 8) {
            Text(summary)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Text(String(format: "$%.2f", amount))
                .font(.system(size: 44, weight: .bold, design: .rounded))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
    }

    private var methodList: some View {
        VStack(spacing: 8) {
            ForEach(paymentManager.methods) { method in
                Button {
                    paymentManager.selectMethod(method)
                } label: {
                    HStack {
                        Image(systemName: method.type.iconName)
                            .font(.title3)
                            .frame(width: 36, height: 36)
                            .background(Circle().fill(Color.mint.opacity(0.2)))
                        VStack(alignment: .leading, spacing: 2) {
                            Text(method.displayName).font(.subheadline.weight(.semibold))
                            Text(method.nickname).font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        if paymentManager.selectedMethodID == method.id {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(.mint)
                        }
                    }
                    .padding()
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .stroke(paymentManager.selectedMethodID == method.id ? Color.mint : Color.clear, lineWidth: 2)
                            .background(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .fill(Color(uiColor: .secondarySystemBackground))
                            )
                    )
                }
                .buttonStyle(.plain)
                .contextMenu {
                    if method.type != .applePay {
                        Button(role: .destructive) {
                            paymentManager.removeMethod(method)
                        } label: {
                            Label("Remove", systemImage: "trash")
                        }
                    }
                }
            }
        }
    }

    private var payButton: some View {
        VStack(spacing: 8) {
            if paymentManager.selectedMethod?.type == .applePay && PaymentManager.applePaySupported {
                ApplePayButton {
                    triggerCharge()
                }
                .frame(height: 50)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            } else {
                Button {
                    triggerCharge()
                } label: {
                    if paymentManager.processing {
                        ProgressView()
                            .tint(.black)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                    } else {
                        Text("Pay \(String(format: "$%.2f", amount))")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                    }
                }
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(Color.mint)
                )
                .foregroundStyle(.black)
                .disabled(paymentManager.processing)
            }
            Text("Encrypted • iOS native checkout")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
    }

    private func triggerCharge() {
        paymentManager.charge(amount: amount, summary: summary) { success in
            if success {
                onComplete(true)
                dismiss()
            }
        }
    }
}

struct ApplePayButton: UIViewRepresentable {
    let action: () -> Void

    func makeCoordinator() -> Coordinator { Coordinator(action: action) }

    func makeUIView(context: Context) -> PKPaymentButton {
        let button = PKPaymentButton(paymentButtonType: .buy, paymentButtonStyle: .black)
        button.addTarget(context.coordinator, action: #selector(Coordinator.tapped), for: .touchUpInside)
        return button
    }

    func updateUIView(_ uiView: PKPaymentButton, context: Context) {}

    final class Coordinator: NSObject {
        let action: () -> Void
        init(action: @escaping () -> Void) { self.action = action }
        @objc func tapped() { action() }
    }
}

struct AddCardView: View {
    @EnvironmentObject var paymentManager: PaymentManager
    @Environment(\.dismiss) var dismiss

    @State private var type: PaymentType = .visa
    @State private var nickname: String = ""
    @State private var cardNumber: String = ""
    @State private var expiry: String = ""
    @State private var cvv: String = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Card Type") {
                    Picker("Type", selection: $type) {
                        Text("Visa").tag(PaymentType.visa)
                        Text("Mastercard").tag(PaymentType.mastercard)
                    }
                    .pickerStyle(.segmented)
                }
                Section("Card Details") {
                    TextField("Nickname", text: $nickname)
                    TextField("Card Number", text: $cardNumber)
                        .keyboardType(.numberPad)
                    HStack {
                        TextField("MM/YY", text: $expiry)
                        TextField("CVV", text: $cvv)
                            .keyboardType(.numberPad)
                    }
                }
            }
            .navigationTitle("Add Card")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .primaryAction) {
                    Button("Save") {
                        let last4 = String(cardNumber.suffix(4))
                        paymentManager.addCard(
                            type: type,
                            last4: last4.isEmpty ? "0000" : last4,
                            nickname: nickname.isEmpty ? "\(type.rawValue) card" : nickname
                        )
                        dismiss()
                    }
                    .disabled(cardNumber.count < 4)
                }
            }
        }
    }
}
