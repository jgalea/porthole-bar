import Foundation

struct CameraInfo: Codable, Sendable, Equatable {
    let name: String
    let ip: String?
    let hasUid: Bool?

    enum CodingKeys: String, CodingKey {
        case name, ip
        case hasUid = "has_uid"
    }
}

struct CameraStatus: Codable, Sendable, Equatable {
    let name: String
    let model: String?
    let hardware: String?
    let firmware: String?
    let ip: String?
    let time: String?
    let ntpEnabled: Bool?
    let via: String?
    let online: Bool
    let error: String?

    enum CodingKeys: String, CodingKey {
        case name, model, hardware, firmware, ip, time, via, online, error
        case ntpEnabled = "ntp_enabled"
    }
}

struct SnapResult: Codable, Sendable, Equatable {
    let name: String
    let path: String?
    let bytes: Int?
    let via: String?
    let error: String?
}

enum Contract {
    static func cameras(from data: Data) throws -> [CameraInfo] {
        try JSONDecoder().decode([CameraInfo].self, from: data)
    }

    static func statuses(from data: Data) throws -> [CameraStatus] {
        try JSONDecoder().decode([CameraStatus].self, from: data)
    }

    static func snap(from data: Data) throws -> SnapResult {
        try JSONDecoder().decode(SnapResult.self, from: data)
    }
}
