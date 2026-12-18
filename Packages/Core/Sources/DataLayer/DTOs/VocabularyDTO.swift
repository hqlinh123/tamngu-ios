import Foundation
import Domain

/// Dữ liệu từ vựng đúng như API trả về. Mapper `toDomain()` đổi sang entity của Domain,
/// để Domain và Presentation không phụ thuộc vào định dạng JSON.
struct WordDTO: Decodable {
    struct ExampleDTO: Decodable { let text: String; let translation: String }
    let id: String
    let vi: String
    let en: String
    let ipa: String?
    let ja: String
    let kana: String?
    let romaji: String?
    let zh: String
    let pinyin: String?
    let hanViet: String?
    let pos: String?
    let level: String?
    let examples: [ExampleDTO]?
    let collocations: [String]?
    let mastery: String?

    func toDomain() -> Word {
        Word(id: id, vietnamese: vi, english: en, ipa: ipa, japanese: ja, kana: kana, romaji: romaji, chinese: zh, pinyin: pinyin,
             hanViet: hanViet, partOfSpeech: pos, level: level,
             examples: (examples ?? []).map { Word.Example($0.text, $0.translation) },
             collocations: collocations ?? [], mastery: Word.Mastery(rawValue: mastery ?? "") ?? .new)
    }
}

struct DeckDTO: Decodable {
    let id: String
    let title: String
    let subtitle: String
    let wordCount: Int
    let progress: Double?
    let source: String
    let icon: String

    func toDomain() -> Deck {
        Deck(id: id, title: title, subtitle: subtitle, wordCount: wordCount, progress: progress ?? 0,
             source: Deck.Source(rawValue: source) ?? .topic, icon: icon)
    }
}

struct GradeRequestDTO: Encodable { let grade: String }
struct GenerateDeckRequestDTO: Encodable { let topic: String }
