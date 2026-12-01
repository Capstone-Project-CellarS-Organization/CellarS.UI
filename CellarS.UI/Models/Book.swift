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
    var rightsType: String? = nil
    var licenseName: String? = nil
    var rightsEvidenceUrl: String? = nil
    var rightsHolderName: String? = nil
    var loanBorrowedAt: String? = nil
    var loanDueAt: String? = nil
    var loanStatus: String? = nil
    var loanRenewalCount: Int? = nil
    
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
        case loanRenewalCount
    }

    var loanDueDate: Date? {
        guard let loanDueAt else { return nil }

        let fractional = ISO8601DateFormatter()
        fractional.formatOptions = [
            .withInternetDateTime,
            .withFractionalSeconds
        ]

        let plain = ISO8601DateFormatter()

        // Loan dates are stored as UTC by the backend.
        // SQL-backed responses may omit the timezone suffix.
        for value in [loanDueAt, loanDueAt + "Z"] {
            if let date = fractional.date(from: value)
                ?? plain.date(from: value) {
                return date
            }
        }

        return nil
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
