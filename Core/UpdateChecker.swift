//  Waraq - A native macOS animated wallpaper app.
//  Copyright (C) 2026 Omar A. Othman
//
//  This program is free software: you can redistribute it
//  and/or modify it under the terms of the GNU General
//  Public License as published by the Free Software
//  Foundation, either version 3 of the License, or (at
//  your option) any later version.
//
//  This program is distributed in the hope that it will
//  be useful, but WITHOUT ANY WARRANTY; without even the
//  implied warranty of MERCHANTABILITY or FITNESS FOR A
//  PARTICULAR PURPOSE. See the GNU General Public License
//  for more details.
//
//  You should have received a copy of the GNU General
//  Public License along with this program. If not, see
//  <https://www.gnu.org/licenses/>.
//

import Foundation

/// A dotted version number such as "1.10.0", compared numerically.
/// A leading "v" and any "-rc1" style suffix are ignored.
struct AppVersion: Comparable, CustomStringConvertible {
    let description: String
    private let components: [Int]

    init?(_ text: String) {
        var core = text.prefix { $0 != "-" && $0 != "+" }
        if core.first == "v" {
            core = core.dropFirst()
        }
        let parts = core.split(separator: ".", omittingEmptySubsequences: false)
        let numbers = parts.compactMap { Int($0) }
        guard numbers.count == parts.count else { return nil }
        description = String(core)
        components = numbers
    }

    static func == (lhs: AppVersion, rhs: AppVersion) -> Bool {
        !(lhs < rhs) && !(rhs < lhs)
    }

    static func < (lhs: AppVersion, rhs: AppVersion) -> Bool {
        for index in 0..<max(lhs.components.count, rhs.components.count) {
            let left = index < lhs.components.count ? lhs.components[index] : 0
            let right = index < rhs.components.count ? rhs.components[index] : 0
            if left != right {
                return left < right
            }
        }
        return false
    }
}

enum UpdateStatus: Equatable {
    case idle
    case checking
    case upToDate
    case available(version: String, page: URL)
    case failed(UpdateCheckError)
}

enum UpdateCheckError: Error {
    case unreachable
    case rateLimited
    case badResponse

    var message: String {
        switch self {
        case .unreachable:
            "Could not reach GitHub. Check your internet connection."
        case .rateLimited:
            "GitHub is limiting requests right now. Try again later."
        case .badResponse:
            "Could not check. GitHub sent an unexpected response."
        }
    }
}

/// Asks GitHub for the latest Waraq release. Runs only when the user
/// clicks "Check now". Sends no token, cookies, or app details, and
/// never downloads or installs anything.
struct UpdateChecker {
    typealias Fetch = (URLRequest) async throws -> (Data, URLResponse)

    static let endpoint = "https://api.github.com/repos/bahamut42/waraq/releases/latest"
    private static let releasesPath = "/bahamut42/waraq/releases/"

    static var installedVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"]
            as? String ?? "0.0"
    }

    var currentVersion = Self.installedVersion
    var fetch: Fetch = { try await URLSession.shared.data(for: $0) }

    func check() async -> UpdateStatus {
        do {
            let release = try await latestRelease()
            guard let latest = AppVersion(release.tagName),
                  let current = AppVersion(currentVersion),
                  release.page.scheme == "https",
                  release.page.host() == "github.com",
                  release.page.path().hasPrefix(Self.releasesPath) else { return .failed(.badResponse) }
            return latest > current
                ? .available(version: latest.description, page: release.page)
                : .upToDate
        } catch let error as UpdateCheckError {
            return .failed(error)
        } catch is URLError {
            return .failed(.unreachable)
        } catch {
            return .failed(.badResponse)
        }
    }

    private func latestRelease() async throws -> GitHubRelease {
        guard let url = URL(string: Self.endpoint) else {
            throw UpdateCheckError.badResponse
        }
        var request = URLRequest(
            url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 15
        )
        request.httpShouldHandleCookies = false
        // GitHub requires a User-Agent. The default one would include
        // the app build and OS version.
        request.setValue("Waraq", forHTTPHeaderField: "User-Agent")
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")

        let (data, response) = try await fetch(request)
        switch (response as? HTTPURLResponse)?.statusCode {
        case 200: return try JSONDecoder().decode(GitHubRelease.self, from: data)
        case 403, 429: throw UpdateCheckError.rateLimited
        default: throw UpdateCheckError.badResponse
        }
    }
}

private struct GitHubRelease: Decodable {
    let tagName: String
    let page: URL

    enum CodingKeys: String, CodingKey {
        case tagName = "tag_name"
        case page = "html_url"
    }
}
