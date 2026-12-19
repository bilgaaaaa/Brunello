import Foundation

/// Publisher, support and in-app legal copy. Fill `supportEmail` before App Store submission.
enum LegalInfo {
    static let publisherName = "Bilge Ozcanbaz"
    static let appName = "Brunello"
    static let bundleID = "com.bilgaaaaa.brunello"

    /// The repository had no support inbox. Leave this `nil` until Bilge adds the real address.
    /// Placeholder — replace with the reachable support email before TestFlight / App Store review.
    static let supportEmail: String? = nil

    /// No hosted privacy URL exists in the repository. The full notice is shown in the app.
    /// Placeholder — add the public Privacy Policy URL in App Store Connect before submission.
    static let hostedPrivacyPolicyURL: URL? = nil

    static var supportEmailDisplay: String {
        supportEmail ?? "PLACEHOLDER — add a support email before App Store submission"
    }

    static var supportMailtoURL: URL? {
        guard let supportEmail else { return nil }
        return URL(string: "mailto:\(supportEmail)")
    }
}

/// The privacy notice (GDPR) and Aydınlatma Metni (KVKK) shown in the app.
enum PrivacyNotice {
    static let title = "Privacy notice"
    static let turkishTitle = "Aydınlatma Metni"

    static let english = """
    Brunello is a private diary for one pet, shared by two invited parents. This notice explains what personal data the app collects, why, who processes it, how long it is kept, and how to delete it.

    Who is responsible
    The publisher is \(LegalInfo.publisherName). Contact: \(LegalInfo.supportEmailDisplay).

    What we collect
    • An anonymous account created on this phone (no email or password).
    • The name and nickname you type, so the other parent and the pet’s notifications can address you.
    • Pet details: name, species, optional picture, and the currency used for shared expenses.
    • Diary entries you log: food, poo, pee, walks or play, health notes, and photos you choose to add.
    • Shared expenses: amount, category, and how the cost is split.
    • A push-notification token for this phone, if you allow notifications.
    • The six-character invite code used to join the family.

    Brunello does not collect your email address, precise location, contacts, or advertising identifiers. It does not send marketing email.

    Why we collect it
    The data is used only to run the shared diary, show both parents the same updates, split pet expenses, and send the other parent a notification in the pet’s voice.

    Who processes it
    • Supabase hosts the database, anonymous sign-in, photo storage, and the notification function.
    • Apple Push Notification service delivers notifications to the other parent’s iPhone.
    No AI provider, payment processor, or email-sending service is used.

    Who can see it
    Only the two parents who joined with the invite code can read the diary, photos and expenses. There is no public feed and no chat.

    How long we keep it
    Family data stays until a parent deletes their account, leaves the family as the last parent, or asks for deletion. Unused invite codes expire after 14 days.

    Your rights
    You can read and correct your name in the Family tab, delete your own diary entries and expenses, report content the other parent added, leave the family, and delete your account in the app (Family → Delete account). Deleting the account removes your membership, push token and anonymous sign-in. If you were the last parent, the pet’s diary and photos are deleted too. You may also write to the publisher to request access, correction or deletion.

    Photos
    Camera and photo-library access are used only when you choose to add a picture of the pet.
    """

    static let turkish = """
    Brunello, iki davetli ebeveynin paylaştığı özel bir evcil hayvan günlüğüdür. Bu aydınlatma metni, hangi kişisel verilerin işlendiğini, amaçlarını, aktarıldığı tarafları, saklama süresini ve silme hakkınızı açıklar.

    Veri sorumlusu
    Yayıncı: \(LegalInfo.publisherName). İletişim: \(LegalInfo.supportEmailDisplay).

    İşlenen veriler
    • Bu telefonda oluşturulan anonim hesap (e-posta veya parola yok).
    • Yazdığınız ad ve evcil hayvanın size hitap ettiği takma ad.
    • Evcil hayvanın adı, türü, isteğe bağlı fotoğrafı ve harcama para birimi.
    • Günlük kayıtları: mama, kaka, çiş, yürüyüş veya oyun, sağlık notları ve eklediğiniz fotoğraflar.
    • Ortak harcamalar: tutar, kategori ve paylaşım.
    • Bildirimlere izin verirseniz bu telefonun anlık bildirim jetonu.
    • Aileye katılmak için kullanılan altı karakterlik davet kodu.

    Brunello e-posta adresinizi, kesin konumunuzu, rehberinizi veya reklam kimliğinizi toplamaz. Pazarlama e-postası göndermez.

    İşleme amaçları
    Veriler yalnızca ortak günlüğü çalıştırmak, her iki ebeveyne aynı güncellemeleri göstermek, masrafları paylaştırmak ve diğer ebeveyne bildirim göndermek için kullanılır.

    Aktarılan taraflar
    • Supabase: veritabanı, anonim oturum, fotoğraf depolama ve bildirim işlevi.
    • Apple Push Notification service: diğer ebeveynin iPhone’una bildirim iletimi.
    Yapay zekâ sağlayıcısı, ödeme kuruluşu veya e-posta gönderim hizmeti kullanılmaz.

    Kimler görebilir
    Günlüğü, fotoğrafları ve harcamaları yalnızca davet koduyla katılan iki ebeveyn görebilir. Herkese açık bir akış veya sohbet yoktur.

    Saklama süresi
    Aile verileri; hesabınızı silene, son ebeveyn olarak aileden ayrılana veya silme talebinde bulunana kadar tutulur. Kullanılmayan davet kodları 14 gün sonra geçersiz olur.

    Haklarınız
    Family sekmesinden adınızı düzeltebilir, kendi kayıtlarınızı silebilir, diğer ebeveynin içeriğini bildirebilir, aileden ayrılabilir ve uygulama içinden hesabınızı silebilirsiniz (Family → Delete account). KVKK kapsamındaki erişim, düzeltme ve silme taleplerinizi yayıncıya da iletebilirsiniz.
    """
}

/// Short terms for using the private two-parent diary.
enum TermsOfUse {
    static let title = "Terms of use"

    static let body = """
    Brunello is a private diary for two invited parents and one pet. There is no public posting, chat, or paid subscription.

    You may join a family only with a valid invite code. Do not share a code with anyone who should not see the pet’s diary.

    You are responsible for the names, notes, photos and expenses you add. Do not upload unlawful, harassing or sexual content. The other parent can report content, leave the family, or ask the publisher to take a reported item down.

    The publisher may remove reported content that breaks these terms. You can stop using Brunello at any time by leaving the family or deleting your account in the Family tab.

    Publisher: \(LegalInfo.publisherName). Support: \(LegalInfo.supportEmailDisplay).
    """
}
