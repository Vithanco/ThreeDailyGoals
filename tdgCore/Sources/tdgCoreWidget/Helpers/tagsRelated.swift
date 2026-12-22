//
//  tagsRelated.swift
//  Three Daily Goals
//
//  Created by Klaus Kneupner on 02/12/2025.
//

import Foundation

// MARK: - Standard Tags

/// Standard tags that are always available and cannot be deleted
public let standardTags = ["work", "private", "high-energy", "low-energy", "big-task", "small-task"]

/// `nil` if the text can't be a tag. Tags are stored as comma-separated text, so a comma would split one.
public func normalizedTag(_ input: String) -> String? {
    let name = input.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    return name.isEmpty || name.contains(",") ? nil : name
}

/// Each tag once, in the given order. A comma separates tags, as in the stored text.
public func normalizedTags(_ inputs: [String]) -> [String] {
    var seen = Set<String>()
    return inputs.flatMap { $0.components(separatedBy: ",") }
        .compactMap(normalizedTag)
        .filter { seen.insert($0).inserted }
}

// MARK: - Taggable Protocol

/// Protocol for objects that support tagging
public protocol Taggable {
    var tags: [String] { get }
    func addTag(_ newTag: String)
    func removeTag(_ oldTag: String)
}

// MARK: - Tag Icon

public let imgTag = "tag"
