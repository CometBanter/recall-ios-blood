import Foundation

struct SafetyRuleCheck: Identifiable, Hashable {
    let id: String
    let label: String
    let passed: Bool
}

struct FormSafetyReport: Hashable {
    let rules: [SafetyRuleCheck]
    let isSafeToAutoLearn: Bool

    var passedCount: Int {
        rules.filter(\.passed).count
    }
}

enum FormSafetyChecker {
    private static let identityKeywords = [
        "full name", "your name", "student name", "student id",
        "roll number", "phone number", "mobile number", "national id",
        "id number", "email", "e-mail", "الاسم", "رقم الجلوس", "البريد"
    ]

    static func evaluate(form: ParsedFormStructure, rawHtml: String) -> FormSafetyReport {
        let lower = rawHtml.lowercased()
        let noSignIn = !lower.contains("accounts.google.com/signin") &&
            !lower.contains("sign in to continue")
        let noEmail = !form.metadata.requiresEmailCollection
        let allowsMultiple = !lower.contains("limit to 1 response") &&
            !lower.contains("you've already responded") &&
            !lower.contains("only one response")

        let hasIdentity = form.fields.contains { field in
            guard field.required,
                  field.type == .shortAnswer || field.type == .paragraph else {
                return false
            }
            let t = field.title.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
            return t == "name" || identityKeywords.contains { t.contains($0) }
        }

        let rules = [
            SafetyRuleCheck(id: "no_signin", label: "No sign-in or Google account needed", passed: noSignIn),
            SafetyRuleCheck(id: "no_email", label: "Doesn't collect email addresses", passed: noEmail),
            SafetyRuleCheck(id: "multi_response", label: "Allows more than one response", passed: allowsMultiple),
            SafetyRuleCheck(id: "quiz_hint", label: "Shows answers after you submit (checked on results page)", passed: true),
            SafetyRuleCheck(id: "no_identity", label: "No required name or ID question", passed: !hasIdentity)
        ]

        return FormSafetyReport(
            rules: rules,
            isSafeToAutoLearn: rules.allSatisfy(\.passed)
        )
    }
}
