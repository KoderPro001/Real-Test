import Foundation
import PassKit
import SwiftUI

final class PaymentManager: NSObject, ObservableObject {
    @Published var methods: [PaymentMethod] = [
        PaymentMethod(type: .applePay, last4: "", nickname: "Apple Pay"),
        PaymentMethod(type: .visa, last4: "4242", nickname: "Personal Visa"),
        PaymentMethod(type: .mastercard, last4: "8210", nickname: "MC Rewards")
    ]
    @Published var selectedMethodID: UUID?
    @Published var lastReceipt: Receipt?
    @Published var processing: Bool = false
    @Published var errorMessage: String?

    private var paymentCompletion: ((Bool) -> Void)?

    override init() {
        super.init()
        selectedMethodID = methods.first?.id
    }

    var selectedMethod: PaymentMethod? {
        methods.first(where: { $0.id == selectedMethodID })
    }

    func selectMethod(_ method: PaymentMethod) {
        selectedMethodID = method.id
    }

    func addCard(type: PaymentType, last4: String, nickname: String) {
        let card = PaymentMethod(type: type, last4: last4, nickname: nickname)
        methods.append(card)
        selectedMethodID = card.id
    }

    func removeMethod(_ method: PaymentMethod) {
        methods.removeAll { $0.id == method.id }
        if selectedMethodID == method.id {
            selectedMethodID = methods.first?.id
        }
    }

    static var applePaySupported: Bool {
        PKPaymentAuthorizationController.canMakePayments(usingNetworks: [.visa, .masterCard, .amex, .discover])
    }

    func charge(amount: Double, summary: String, completion: @escaping (Bool) -> Void) {
        guard let method = selectedMethod else {
            errorMessage = "No payment method selected"
            completion(false)
            return
        }
        processing = true
        errorMessage = nil

        if method.type == .applePay {
            requestApplePay(amount: amount, summary: summary, completion: completion)
        } else {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in
                guard let self = self else { return }
                let success = Double.random(in: 0...1) < 0.97
                self.processing = false
                if success {
                    self.lastReceipt = Receipt(
                        id: UUID(),
                        amount: amount,
                        summary: summary,
                        methodDisplay: method.displayName,
                        date: Date()
                    )
                    completion(true)
                } else {
                    self.errorMessage = "Card declined. Try a different method."
                    completion(false)
                }
            }
        }
    }

    private func requestApplePay(amount: Double, summary: String, completion: @escaping (Bool) -> Void) {
        let request = PKPaymentRequest()
        request.merchantIdentifier = "merchant.com.erides.app"
        request.supportedNetworks = [.visa, .masterCard, .amex, .discover]
        request.merchantCapabilities = .threeDSecure
        request.countryCode = "US"
        request.currencyCode = "USD"
        request.paymentSummaryItems = [
            PKPaymentSummaryItem(label: summary, amount: NSDecimalNumber(value: amount)),
            PKPaymentSummaryItem(label: "E-Rides", amount: NSDecimalNumber(value: amount))
        ]

        guard let controller = PKPaymentAuthorizationController(paymentRequest: request) else {
            self.processing = false
            self.errorMessage = "Apple Pay unavailable on this device"
            completion(false)
            return
        }
        controller.delegate = self
        self.paymentCompletion = { [weak self] success in
            guard let self = self else { return }
            self.processing = false
            if success {
                self.lastReceipt = Receipt(
                    id: UUID(),
                    amount: amount,
                    summary: summary,
                    methodDisplay: "Apple Pay",
                    date: Date()
                )
            } else {
                self.errorMessage = "Apple Pay was cancelled"
            }
            completion(success)
        }
        controller.present(completion: nil)
    }
}

extension PaymentManager: PKPaymentAuthorizationControllerDelegate {
    func paymentAuthorizationController(_ controller: PKPaymentAuthorizationController, didAuthorizePayment payment: PKPayment, handler completion: @escaping (PKPaymentAuthorizationResult) -> Void) {
        completion(PKPaymentAuthorizationResult(status: .success, errors: nil))
        DispatchQueue.main.async { [weak self] in
            self?.paymentCompletion?(true)
            self?.paymentCompletion = nil
        }
    }

    func paymentAuthorizationControllerDidFinish(_ controller: PKPaymentAuthorizationController) {
        controller.dismiss(completion: nil)
        DispatchQueue.main.async { [weak self] in
            if self?.paymentCompletion != nil {
                self?.paymentCompletion?(false)
                self?.paymentCompletion = nil
            }
        }
    }
}

struct Receipt: Identifiable {
    let id: UUID
    let amount: Double
    let summary: String
    let methodDisplay: String
    let date: Date
}

final class UserSession: ObservableObject {
    @Published var displayName: String = "Rider"
    @Published var email: String = "rider@e-rides.app"
    @Published var savedHome: String = "Home"
    @Published var savedWork: String = "Work"
}
