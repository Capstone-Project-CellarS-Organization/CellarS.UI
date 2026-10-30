//
//  Book.swift
//  CellarS.UI
//
//  Created by Astor Song on 2025-10-22.
//

import Foundation

//added hashable for student and educator freach struct AA
struct Book: Identifiable, Codable, Hashable {
    let id: Int
    let title: String
    let author: String
    let genre: String
    let description: String?
    let coverImageUrl: String?
    let isbn: String?
    let status: String
    let publisherName: String
    let publishedAt: String?
    let rightsType: String?
    let licenseName: String?
    let rightsEvidenceUrl: String?
    let rightsHolderName: String?
    let loanBorrowedAt: String?
    let loanDueAt: String?
    let loanStatus: String?
    
    enum CodingKeys: String, CodingKey {
        case id = "bookId"
        case title
        case author
        case genre
        case description
        case coverImageUrl
        case isbn
        case status
        case publisherName
        case publishedAt
        case rightsType
        case licenseName
        case rightsEvidenceUrl
        case rightsHolderName
        case loanBorrowedAt
        case loanDueAt
        case loanStatus
    }

    var loanDueDate: Date? {
        guard let loanDueAt else { return nil }
        let fractional = ISO8601DateFormatter()
        fractional.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return fractional.date(from: loanDueAt) ?? ISO8601DateFormatter().date(from: loanDueAt)
    }

    var loanBorrowedDate: Date? {
        guard let loanBorrowedAt else { return nil }
        let fractional = ISO8601DateFormatter()
        fractional.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return fractional.date(from: loanBorrowedAt) ?? ISO8601DateFormatter().date(from: loanBorrowedAt)
    }

    init(
        id: Int,
        title: String,
        author: String,
        genre: String,
        description: String?,
        coverImageUrl: String?,
        isbn: String?,
        status: String,
        publisherName: String,
        publishedAt: String?,
        rightsType: String? = nil,
        licenseName: String? = nil,
        rightsEvidenceUrl: String? = nil,
        rightsHolderName: String? = nil,
        loanBorrowedAt: String? = nil,
        loanDueAt: String? = nil,
        loanStatus: String? = nil
    ) {
        self.id = id
        self.title = title
        self.author = author
        self.genre = genre
        self.description = description
        self.coverImageUrl = coverImageUrl
        self.isbn = isbn
        self.status = status
        self.publisherName = publisherName
        self.publishedAt = publishedAt
        self.rightsType = rightsType
        self.licenseName = licenseName
        self.rightsEvidenceUrl = rightsEvidenceUrl
        self.rightsHolderName = rightsHolderName
        self.loanBorrowedAt = loanBorrowedAt
        self.loanDueAt = loanDueAt
        self.loanStatus = loanStatus
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(Int.self, forKey: .id)
        title = try container.decode(String.self, forKey: .title)
        author = try container.decode(String.self, forKey: .author)
        genre = try container.decode(String.self, forKey: .genre)
        description = try container.decodeIfPresent(String.self, forKey: .description)
        coverImageUrl = try container.decodeIfPresent(String.self, forKey: .coverImageUrl)
        isbn = try container.decodeIfPresent(String.self, forKey: .isbn)
        status = try container.decode(String.self, forKey: .status)
        publisherName = try container.decode(String.self, forKey: .publisherName)
        publishedAt = try container.decodeIfPresent(String.self, forKey: .publishedAt)
        rightsType = try container.decodeIfPresent(String.self, forKey: .rightsType)
        licenseName = try container.decodeIfPresent(String.self, forKey: .licenseName)
        rightsEvidenceUrl = try container.decodeIfPresent(String.self, forKey: .rightsEvidenceUrl)
        rightsHolderName = try container.decodeIfPresent(String.self, forKey: .rightsHolderName)
        loanBorrowedAt = try container.decodeIfPresent(String.self, forKey: .loanBorrowedAt)
        loanDueAt = try container.decodeIfPresent(String.self, forKey: .loanDueAt)
        loanStatus = try container.decodeIfPresent(String.self, forKey: .loanStatus)
    }
}

var sampleBooks: [Book] = [
    .init(id: 4, title: "The Hobbit", author: "J.R.R. Tolkien", genre: "Fantasy", description: "This popular paperback edition of the classic work of fantasy, with a striking new black cover based on JRR Tolkien’s own design and featuring brand new reproductions of all his drawings and maps.Bilbo Baggins is a hobbit who enjoys a comfortable, unambitious life, rarely travelling further than the pantry of his hobbit-hole in Bag End. But his contentment is disturbed when the wizard, Gandalf, and a company of thirteen dwarves arrive on his doorstep one day to whisk him away on an unexpected journey ‘there and back again’. They have a plot to raid the treasure hoard of Smaug the Magnificent, a large and very dangerous dragon… The prelude to The Lord of the Rings, The Hobbit has sold many millions of copies since its publication in 1937, establishing itself as one of the most beloved and influential books of the twentieth century.", coverImageUrl: "TH", isbn: "", status: "Approved", publisherName: "HarperCollins", publishedAt: ""),
    .init(id: 5, title: "The Fellowship of The Ring", author: "J.R.R. Toklkien", genre: "Fantasy", description: "Continuing the story begun in The Hobbit, this is the first part of Tolkien’s epic masterpiece, The Lord of the Rings, featuring a striking black cover based on Tolkien’s own design, the definitive text, and a detailed map of Middle-earth. Sauron, the Dark Lord, has gathered to him all the Rings of Power – the means by which he intends to rule Middle-earth. All he lacks in his plans for dominion is the One Ring – the ring that rules them all – which has fallen into the hands of the hobbit, Bilbo Baggins. In a sleepy village in the Shire, young Frodo Baggins finds himself faced with an immense task, as his elderly cousin Bilbo entrusts the Ring to his care. Frodo must leave his home and make a perilous journey across Middle-earth to the Cracks of Doom, there to destroy the Ring and foil the Dark Lord in his evil purpose. Part of a set of three paperbacks, this popular edition is once again available in its classic black livery designed by Tolkien himself.", coverImageUrl: "TFOTR", isbn: "", status: "Approved", publisherName: "HarperCollins", publishedAt: ""),
    .init(id: 6, title: "The Two Towers", author: "J.R.R. Tolkien", genre: "Fantasy", description: "Building on the story begun in The Hobbit and The Fellowship of the Ring this is the second part of Tolkien’s epic masterpiece, The Lord of the Rings, featuring a striking black cover based on Tolkien’s own design, the definitive text, and a detailed map of Middle-earth. Frodo and the Companions of the Ring have been beset by danger during their quest to prevent the Ruling Ring from falling into the hands of the Dark Lord by destroying it in the Cracks of Doom. They have lost the wizard, Gandalf, in the battle with an evil spirit in the Mines of Moria; and at the Falls of Rauros, Boromir, seduced by the power of the Ring, tried to seize it by force. While Frodo and Sam made their escape the rest of the company were attacked by Orcs. Now they continue their journey alone down the great River Anduin – alone, that is, save for the mysterious creeping figure that follows wherever they go.", coverImageUrl: "TTT", isbn: "", status: "Approved", publisherName: "HarperCollins", publishedAt: "")
]

var myBook: [Book] = [
    .init(id: 1, title: "The Insomnia Breakthrough", author: "Catherine Coleman", genre: "Health", description: "Imagine drifting into a deep, unbroken sleep with ease and waking up each day feeling refreshed and full of energy. This isn't an unreachable dream—it's entirely within your grasp. The advice in this book will help you get there!", coverImageUrl: "TIB", isbn: "", status: "Approved", publisherName: "Independently published", publishedAt: ""),
    .init(id: 2, title: "The Brother's War", author: "Jeff Grubb", genre: "Fantasy", description: "The Myth. The Magic. Dominarian legends speak of a mighty conflict, obscured by the mists of history. Of a conflict between the brothers Urza and Mishra for supremacy on the continent of Terisiare. Of titantic engines that scarred and twisted the very planet. Of a final battle that sank continents and shook the skies. The saga of the Brothers’ War.", coverImageUrl: "TBW", isbn: "", status: "Approved", publisherName: "Wizards of the Coast", publishedAt: ""),
    .init(id: 3, title: "Alignment: An Unlikely Road to Bethlehem", author: "Brad Baldwin", genre: "Spirituality", description: "Alignment is a story of hope, healing, and humanity as a small-town American INFJ battles himself, life, and the world seeking to decipher his own life purpose. On the outside, he led an unconventional life path. Culpeper to Los Angeles. Paramount Pictures to the Himalayan foothills. Bollywood to Gandhi Ashram in Ahmedabad, Gujarat. Building nonprofits. Chasing purpose. The Gandhi/King unity project. Troop 1992 Mark Twain. Decades in India.", coverImageUrl: "ALI", isbn: "", status: "Approved", publisherName: "Project 10-15", publishedAt: "")
]

var myCollection: [Book] = [
    .init(id: 1, title: "The Insomnia Breakthrough", author: "Catherine Coleman", genre: "Health", description: "Imagine drifting into a deep, unbroken sleep with ease and waking up each day feeling refreshed and full of energy. This isn't an unreachable dream—it's entirely within your grasp. The advice in this book will help you get there!", coverImageUrl: "TIB", isbn: "", status: "Approved", publisherName: "Independently published", publishedAt: ""),
    .init(id: 2, title: "The Brother's War", author: "Jeff Grubb", genre: "Fantasy", description: "The Myth. The Magic. Dominarian legends speak of a mighty conflict, obscured by the mists of history. Of a conflict between the brothers Urza and Mishra for supremacy on the continent of Terisiare. Of titantic engines that scarred and twisted the very planet. Of a final battle that sank continents and shook the skies. The saga of the Brothers’ War.", coverImageUrl: "TBW", isbn: "", status: "Approved", publisherName: "Wizards of the Coast", publishedAt: ""),
    .init(id: 3, title: "Alignment: An Unlikely Road to Bethlehem", author: "Brad Baldwin", genre: "Spirituality", description: "Alignment is a story of hope, healing, and humanity as a small-town American INFJ battles himself, life, and the world seeking to decipher his own life purpose. On the outside, he led an unconventional life path. Culpeper to Los Angeles. Paramount Pictures to the Himalayan foothills. Bollywood to Gandhi Ashram in Ahmedabad, Gujarat. Building nonprofits. Chasing purpose. The Gandhi/King unity project. Troop 1992 Mark Twain. Decades in India.", coverImageUrl: "ALI", isbn: "", status: "Approved", publisherName: "Project 10-15", publishedAt: "")
]

var libraryList: [Book] = [
    .init(id: 1, title: "The Insomnia Breakthrough", author: "Catherine Coleman", genre: "Health", description: "Imagine drifting into a deep, unbroken sleep with ease and waking up each day feeling refreshed and full of energy. This isn't an unreachable dream—it's entirely within your grasp. The advice in this book will help you get there!", coverImageUrl: "TIB", isbn: "", status: "Approved", publisherName: "Independently published", publishedAt: ""),
    .init(id: 2, title: "The Brother's War", author: "Jeff Grubb", genre: "Fantasy", description: "The Myth. The Magic. Dominarian legends speak of a mighty conflict, obscured by the mists of history. Of a conflict between the brothers Urza and Mishra for supremacy on the continent of Terisiare. Of titantic engines that scarred and twisted the very planet. Of a final battle that sank continents and shook the skies. The saga of the Brothers’ War.", coverImageUrl: "TBW", isbn: "", status: "Approved", publisherName: "Wizards of the Coast", publishedAt: ""),
    .init(id: 3, title: "Alignment: An Unlikely Road to Bethlehem", author: "Brad Baldwin", genre: "Spirituality", description: "Alignment is a story of hope, healing, and humanity as a small-town American INFJ battles himself, life, and the world seeking to decipher his own life purpose. On the outside, he led an unconventional life path. Culpeper to Los Angeles. Paramount Pictures to the Himalayan foothills. Bollywood to Gandhi Ashram in Ahmedabad, Gujarat. Building nonprofits. Chasing purpose. The Gandhi/King unity project. Troop 1992 Mark Twain. Decades in India.", coverImageUrl: "ALI", isbn: "", status: "Approved", publisherName: "Project 10-15", publishedAt: "")
]

var relatedBooks: [Book] = [
    .init(id: 1, title: "The Insomnia Breakthrough", author: "Catherine Coleman", genre: "Health", description: "Imagine drifting into a deep, unbroken sleep with ease and waking up each day feeling refreshed and full of energy. This isn't an unreachable dream—it's entirely within your grasp. The advice in this book will help you get there!", coverImageUrl: "TIB", isbn: "", status: "Approved", publisherName: "Independently published", publishedAt: ""),
    .init(id: 2, title: "The Brother's War", author: "Jeff Grubb", genre: "Fantasy", description: "The Myth. The Magic. Dominarian legends speak of a mighty conflict, obscured by the mists of history. Of a conflict between the brothers Urza and Mishra for supremacy on the continent of Terisiare. Of titantic engines that scarred and twisted the very planet. Of a final battle that sank continents and shook the skies. The saga of the Brothers’ War.", coverImageUrl: "TBW", isbn: "", status: "Approved", publisherName: "Wizards of the Coast", publishedAt: ""),
    .init(id: 3, title: "Alignment: An Unlikely Road to Bethlehem", author: "Brad Baldwin", genre: "Spirituality", description: "Alignment is a story of hope, healing, and humanity as a small-town American INFJ battles himself, life, and the world seeking to decipher his own life purpose. On the outside, he led an unconventional life path. Culpeper to Los Angeles. Paramount Pictures to the Himalayan foothills. Bollywood to Gandhi Ashram in Ahmedabad, Gujarat. Building nonprofits. Chasing purpose. The Gandhi/King unity project. Troop 1992 Mark Twain. Decades in India.", coverImageUrl: "ALI", isbn: "", status: "Approved", publisherName: "Project 10-15", publishedAt: "")
]
