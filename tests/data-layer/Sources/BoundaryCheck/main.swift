import Foundation

// Boundary-value checks for Brunello's real domain thresholds.
// The app sources are copied in by tests/run.sh; this file is the only one that lives here.

setvbuf(stdout, nil, _IONBF, 0)
var passed = 0
func check(_ condition: Bool, _ label: String) {
    guard condition else { print("FAIL  \(label)"); exit(1) }
    passed += 1
    print("PASS  \(label)")
}

func repeated(_ character: Character, _ count: Int) -> String {
    String(repeating: character, count: count)
}

// MARK: - Names, nicknames and invite codes

check(NameRules.parentNameLimit == 12, "parent names stay capped at 12")
check(NameRules.petNameLimit == 20, "pet names stay capped at 20")
check(NameRules.inviteCodeLength == 6, "invite codes stay 6 characters")

check(!NameRules.isValidParentName(""), "an empty parent name is refused")
check(!NameRules.isValidParentName("   "), "a parent name of only spaces is refused")
check(NameRules.isValidParentName("A"), "a one-letter parent name is accepted")
check(NameRules.isValidParentName(repeated("A", 12)), "a 12-letter parent name is accepted")
check(!NameRules.isValidParentName(repeated("A", 13)), "a 13-letter parent name is refused")
check(NameRules.isValidParentName("  Sofia  "), "spaces around a parent name are ignored")
check(NameRules.isValidParentName("Jean-Luc"), "a hyphenated parent name is accepted")
check(NameRules.isValidParentName("O'Neil"), "an apostrophe in a parent name is accepted")
check(!NameRules.isValidParentName("1Sofia"), "a parent name must start with a letter")
check(!NameRules.isValidParentName("Sofia!"), "punctuation other than apostrophe or hyphen is refused")
check(NameRules.isValidParentName("Papà"), "an accented parent name is accepted")

check(!NameRules.isValidPetName(""), "an empty pet name is refused")
check(NameRules.isValidPetName("B"), "a one-letter pet name is accepted")
check(NameRules.isValidPetName(repeated("B", 20)), "a 20-letter pet name is accepted")
check(!NameRules.isValidPetName(repeated("B", 21)), "a 21-letter pet name is refused")
check(NameRules.isValidPetName("  Bruno  "), "spaces around a pet name are ignored")
check(NameRules.isValidPetName("Bruno 2"), "a pet name may include a digit")

check(!NameRules.isValidInviteCode("ABC12"), "a 5-character invite code is refused")
check(NameRules.isValidInviteCode("ABC123"), "a 6-character invite code is accepted")
check(!NameRules.isValidInviteCode("ABC1234"), "a 7-character invite code is refused")
check(NameRules.isValidInviteCode("abc-123"), "spaces and dashes in an invite code are ignored")
check(NameRules.isValidInviteCode("AB C1 23"), "spaces inside an invite code are ignored")
check(NameRules.cleanInviteCode("ab-c 12!") == "ABC12", "invite-code cleaning keeps only letters and digits")
check(!NameRules.isValidInviteCode("!!!!"), "an invite code of only punctuation is refused")

// MARK: - Money amounts and splits

check(Money.maxAmountCents == 10_000_000, "an expense stays capped at 100000.00")
check(Money.cents(from: "0.01") == 1, "one cent is the smallest accepted amount")
check(Money.cents(from: "0") == nil && Money.cents(from: "0.00") == nil, "zero is refused")
check(Money.cents(from: "100000") == 10_000_000, "100000.00 is accepted")
check(Money.cents(from: "100000.00") == 10_000_000, "100000.00 with cents is accepted")
check(Money.cents(from: "100000.01") == nil, "one cent over the cap is refused")
check(Money.cents(from: "99999.99") == 9_999_999, "one cent under the cap is accepted")
check(Money.cents(from: "12.3") == 1230, "one decimal digit is read as tens of cents")
check(Money.cents(from: "12.34") == 1234, "two decimal digits are accepted")
check(Money.cents(from: "12.345") == nil, "three decimal digits are refused")
check(Money.cents(from: "12.") == 1200, "a trailing separator is tolerated")

check(ExpenseSplit.half.owedCents(amountCents: 1, customOwedCents: nil) == 0, "half of one cent leaves the odd cent with the payer")
check(ExpenseSplit.half.owedCents(amountCents: 2, customOwedCents: nil) == 1, "half of two cents is one cent")
check(ExpenseSplit.custom.owedCents(amountCents: 900, customOwedCents: 0) == 0, "a custom part of zero is allowed")
check(ExpenseSplit.custom.owedCents(amountCents: 900, customOwedCents: 900) == 900, "a custom part equal to the amount is allowed")
check(ExpenseSplit.custom.owedCents(amountCents: 900, customOwedCents: 901) == nil, "a custom part one cent over the amount is refused")

// MARK: - Day, month and timezone boundaries

var rome = Calendar(identifier: .gregorian)
rome.timeZone = TimeZone(identifier: "Europe/Rome")!
rome.locale = Locale(identifier: "en_US_POSIX")

func romeDate(_ year: Int, _ month: Int, _ day: Int, _ hour: Int, _ minute: Int, _ second: Int) -> Date {
    rome.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute, second: second))!
}

let lastInstantOfJanuary = romeDate(2026, 1, 31, 23, 59, 59)
let firstInstantOfFebruary = romeDate(2026, 2, 1, 0, 0, 0)
let januaryNoon = romeDate(2026, 1, 15, 12, 0, 0)
let petID = UUID()
let parentID = UUID()

func expense(_ cents: Int, at date: Date, category: ExpenseCategory = .food, owed: Int = 0) -> Expense {
    Expense(id: UUID(), petID: petID, parentID: parentID, category: category, amountCents: cents, owedCents: owed, spentAt: date)
}

let januaryExpense = expense(1000, at: lastInstantOfJanuary, owed: 500)
let februaryExpense = expense(2000, at: firstInstantOfFebruary, owed: 1000)
let monthExpenses = [januaryExpense, februaryExpense]

check(rome.isDate(lastInstantOfJanuary, inSameDayAs: romeDate(2026, 1, 31, 0, 0, 0)), "23:59:59 still belongs to that calendar day")
check(!rome.isDate(firstInstantOfFebruary, inSameDayAs: lastInstantOfJanuary), "midnight starts the next calendar day")
check(rome.isDate(lastInstantOfJanuary, equalTo: januaryNoon, toGranularity: .month), "the last second of January is still January")
check(!rome.isDate(firstInstantOfFebruary, equalTo: januaryNoon, toGranularity: .month), "the first second of February is a new month")

check(Money.spending(in: monthExpenses, monthOf: januaryNoon, calendar: rome) == [CategoryTotal(category: .food, amountCents: 1000)], "January spending stops at the last second of the month")
check(Money.spending(in: monthExpenses, monthOf: firstInstantOfFebruary, calendar: rome) == [CategoryTotal(category: .food, amountCents: 2000)], "February spending starts at midnight on the first")

let januaryParts = Money.parts(in: monthExpenses, monthOf: januaryNoon, myParentID: parentID, calendar: rome)
check(januaryParts.mine == 500 && januaryParts.other == 500, "January shares ignore February expenses")
let februaryParts = Money.parts(in: monthExpenses, monthOf: firstInstantOfFebruary, myParentID: parentID, calendar: rome)
check(februaryParts.mine == 1000 && februaryParts.other == 1000, "February shares ignore January expenses")

var utc = Calendar(identifier: .gregorian)
utc.timeZone = TimeZone(secondsFromGMT: 0)!
utc.locale = Locale(identifier: "en_US_POSIX")
// 31 January 23:30 UTC is already 1 February 00:30 in Rome.
let lateJanuaryUTC = utc.date(from: DateComponents(year: 2026, month: 1, day: 31, hour: 23, minute: 30, second: 0))!
let utcEveningExpense = expense(3000, at: lateJanuaryUTC)
check(Money.spending(in: [utcEveningExpense], monthOf: januaryNoon, calendar: utc) == [CategoryTotal(category: .food, amountCents: 3000)], "the same instant is still January in UTC")
check(Money.spending(in: [utcEveningExpense], monthOf: januaryNoon, calendar: rome).isEmpty, "the same instant is already February in Rome")
check(Money.spending(in: [utcEveningExpense], monthOf: firstInstantOfFebruary, calendar: rome) == [CategoryTotal(category: .food, amountCents: 3000)], "Rome counts that instant in February")

// Europe/Rome springs forward on 29 March 2026: 02:00 becomes 03:00.
let beforeSpringForward = romeDate(2026, 3, 29, 1, 59, 59)
let afterSpringForward = romeDate(2026, 3, 29, 3, 0, 0)
check(rome.isDate(beforeSpringForward, inSameDayAs: afterSpringForward), "the skipped DST hour stays on the same calendar day")
check(rome.isDate(beforeSpringForward, equalTo: afterSpringForward, toGranularity: .month), "the skipped DST hour stays in the same month")

// MARK: - Diary summary and fetch limits

check(Species.summaryKindCount == 4, "the day summary shows four kinds")
check(Array(Species.dog.kinds.prefix(Species.summaryKindCount)) == [.food, .poo, .pee, .walk], "a dog's summary is meals, poos, pees and walks")
check(Array(Species.cat.kinds.prefix(Species.summaryKindCount)) == [.food, .poo, .pee, .play], "a cat's summary is meals, poos, pees and plays")
check(Species.dog.kinds.count == 6 && Species.cat.kinds.count == 6, "each species offers six log buttons")
check(AppConfig.entriesLimit == 1000, "the diary loads at most 1000 newest entries")
check(AppConfig.photoMaxDimension == 1600, "uploaded photos stay within 1600 pixels on the longest side")

print("\nALL \(passed) BOUNDARY CHECKS PASSED")
