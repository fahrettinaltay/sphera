import Foundation

public enum FetchError: LocalizedError, Equatable {
    case invalidResponse
    case httpStatus(Int)
    case graphQLError(String)
    case userNotFound

    public var errorDescription: String? {
        switch self {
        case .invalidResponse: return "Invalid response from GitHub."
        case .httpStatus(let code): return "GitHub API returned HTTP \(code)."
        case .graphQLError(let message): return message
        case .userNotFound: return "GitHub user not found."
        }
    }
}

/// Fetches yearly contribution weeks from the GitHub GraphQL API.
public final class GitHubGraphQLFetcher: ContributionFetching {
    private let endpoint = URL(string: "https://api.github.com/graphql")!

    public init() {}

    public func fetch(username: String, token: String) async throws -> [ContributionWeek] {
        let query = """
        query($login: String!) {
          user(login: $login) {
            contributionsCollection {
              contributionCalendar {
                weeks {
                  firstDay
                  contributionDays {
                    date
                    weekday
                    contributionCount
                    contributionLevel
                  }
                }
              }
            }
          }
        }
        """

        let payload: [String: Any] = [
            "query": query,
            "variables": ["login": username]
        ]

        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.timeoutInterval = 20
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Sphera/1.0", forHTTPHeaderField: "User-Agent")
        request.httpBody = try JSONSerialization.data(withJSONObject: payload)

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw FetchError.invalidResponse
        }
        guard (200...299).contains(http.statusCode) else {
            throw FetchError.httpStatus(http.statusCode)
        }

        let decoded = try JSONDecoder().decode(GraphQLResponse.self, from: data)
        if let firstError = decoded.errors?.first?.message {
            throw FetchError.graphQLError(firstError)
        }
        guard let weeks = decoded.data?.user?.contributionsCollection.contributionCalendar.weeks else {
            throw FetchError.userNotFound
        }

        return weeks.map { week in
            ContributionWeek(
                id: week.firstDay,
                firstDay: week.firstDay,
                days: week.contributionDays.map { day in
                    ContributionDay(
                        id: day.date,
                        date: day.date,
                        weekday: day.weekday,
                        count: day.contributionCount,
                        level: Self.mapLevel(day.contributionLevel)
                    )
                }
            )
        }
    }

    static func mapLevel(_ raw: String) -> Int {
        switch raw {
        case "FIRST_QUARTILE": return 1
        case "SECOND_QUARTILE": return 2
        case "THIRD_QUARTILE": return 3
        case "FOURTH_QUARTILE": return 4
        default: return 0
        }
    }

    private struct GraphQLResponse: Decodable {
        let data: DataNode?
        let errors: [ErrorNode]?

        struct ErrorNode: Decodable { let message: String }
        struct DataNode: Decodable { let user: UserNode? }
        struct UserNode: Decodable { let contributionsCollection: CollectionNode }
        struct CollectionNode: Decodable { let contributionCalendar: CalendarNode }
        struct CalendarNode: Decodable { let weeks: [WeekNode] }
        struct WeekNode: Decodable {
            let firstDay: String
            let contributionDays: [DayNode]
        }
        struct DayNode: Decodable {
            let date: String
            let weekday: Int
            let contributionCount: Int
            let contributionLevel: String
        }
    }
}
