import SwiftUI

/// Full-screen privacy notice, including the Turkish Aydınlatma Metni.
struct PrivacyNoticeView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text(PrivacyNotice.english)
                        .font(.body)
                        .foregroundStyle(Theme.ink)
                    Divider()
                    Text(PrivacyNotice.turkishTitle)
                        .font(.title3.bold())
                        .foregroundStyle(Theme.ink)
                    Text(PrivacyNotice.turkish)
                        .font(.body)
                        .foregroundStyle(Theme.ink)
                }
                .padding(Theme.screenPadding)
            }
            .background(Theme.background)
            .navigationTitle(PrivacyNotice.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

/// Full-screen terms of use.
struct TermsOfUseView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                Text(TermsOfUse.body)
                    .font(.body)
                    .foregroundStyle(Theme.ink)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(Theme.screenPadding)
            }
            .background(Theme.background)
            .navigationTitle(TermsOfUse.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

/// Tappable privacy and terms links used on onboarding and in Family.
struct LegalLinks: View {
    @State private var isShowingPrivacy = false
    @State private var isShowingTerms = false

    var body: some View {
        VStack(spacing: 8) {
            Button("Privacy notice / Aydınlatma Metni") { isShowingPrivacy = true }
            Button("Terms of use") { isShowingTerms = true }
        }
        .font(.footnote.weight(.semibold))
        .foregroundStyle(Theme.brand)
        .sheet(isPresented: $isShowingPrivacy) { PrivacyNoticeView() }
        .sheet(isPresented: $isShowingTerms) { TermsOfUseView() }
    }
}

/// Publisher, support contact and legal documents, shown in the Family tab.
struct LegalCard: View {
    @State private var isShowingPrivacy = false
    @State private var isShowingTerms = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("About Brunello").font(.headline).foregroundStyle(Theme.ink)
            labeled("Publisher", LegalInfo.publisherName)
            labeled("Support", LegalInfo.supportEmailDisplay)
            if let mailto = LegalInfo.supportMailtoURL {
                Link("Email support", destination: mailto)
                    .font(.subheadline.weight(.semibold))
            }
            if LegalInfo.supportEmail == nil {
                Text("A real support email is still missing from the repository. Bilge needs to add it before App Store submission.")
                    .font(.footnote)
                    .foregroundStyle(Theme.inkSoft)
            }
            Button("Privacy notice / Aydınlatma Metni") { isShowingPrivacy = true }
                .font(.subheadline.weight(.semibold))
            Button("Terms of use") { isShowingTerms = true }
                .font(.subheadline.weight(.semibold))
        }
        .card()
        .sheet(isPresented: $isShowingPrivacy) { PrivacyNoticeView() }
        .sheet(isPresented: $isShowingTerms) { TermsOfUseView() }
    }

    private func labeled(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.caption.weight(.heavy)).foregroundStyle(Theme.inkSoft)
            Text(value).font(.subheadline).foregroundStyle(Theme.ink)
        }
    }
}

/// Asks why a diary line or photo should be reviewed.
struct ReportSheet: View {
    let onReport: (String) -> Void

    @Environment(\.dismiss) private var dismiss

    private let reasons: [(id: String, label: String)] = [
        ("inappropriate", "Inappropriate photo or content"),
        ("harassment", "Harassment"),
        ("spam", "Spam"),
        ("other", "Something else"),
    ]

    var body: some View {
        NavigationStack {
            List(reasons, id: \.id) { reason in
                Button(reason.label) {
                    onReport(reason.id)
                    dismiss()
                }
            }
            .navigationTitle("Report")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium])
    }
}
