//
//  FirestoreUserRepository.swift
//  WhereAreYou
//
//  Created by 이상유 on 2026-09-03.
//

import Foundation
import FirebaseFirestore

/// UserRepository의 Firestore 구현체
final class FirestoreUserRepository: UserRepository {

    /// Firestore `in` 질의 한 번에 넣을 수 있는 값 개수
    private static let inQueryLimit = 30

    private let db = Firestore.firestore()

    func createUserIfNeeded(userID: String, nickname: String) async throws -> User {
        let docRef = db.collection("users").document(userID)

        do {
            let result = try await db.runTransaction { transaction, errorPointer in
                let snapshot: DocumentSnapshot
                do {
                    snapshot = try transaction.getDocument(docRef)
                } catch {
                    errorPointer?.pointee = error as NSError
                    return nil
                }

                if let data = snapshot.data(), snapshot.exists,
                   let dto = UserDTO(data: data) {
                    return dto.toDomain(id: userID)
                }

                let userData: [String: Any] = [
                    "nickname": nickname,
                    "profileImage": "basic",
                    "defaultTransportMode": "TRANSIT",
                    "locationSharingScope": UserDTO.value(from: .onlyDuringAppointment),
                    "isNotificationEnabled": true,
                    "appointmentsNotification": [String: Bool](),
                    "createdAt": FieldValue.serverTimestamp()
                ]

                transaction.setData(userData, forDocument: docRef)

                return User(
                    id: userID,
                    nickname: nickname,
                    profileImage: "basic",
                    defaultTransportMode: .transit,
                    locationSharingScope: .onlyDuringAppointment,
                    isNotificationEnabled: true,
                    appointmentsNotification: [:]
                )
            }

            guard let user = result as? User else {
                throw AppError.notFound
            }
            return user
        } catch let error as AppError {
            throw error
        } catch {
            throw FirebaseErrorMapper.map(error)
        }
    }

    func fetchUser(userID: String) async throws -> User {
        do {
            let snapshot = try await db.collection("users").document(userID).getDocument()

            guard let data = snapshot.data(), snapshot.exists,
                  let dto = UserDTO(data: data) else {
                throw AppError.notFound
            }
            return dto.toDomain(id: userID)
        } catch let error as AppError {
            throw error
        } catch {
            throw FirebaseErrorMapper.map(error)
        }
    }

    func fetchUsers(userIDs: Set<String>) async throws -> [String: User] {
        let userIDs = Array(userIDs)

        do {
            return try await withThrowingTaskGroup(of: [String: User].self) { group in
                for start in stride(from: 0, to: userIDs.count, by: Self.inQueryLimit) {
                    let chunk = Array(userIDs[start..<min(start + Self.inQueryLimit, userIDs.count)])
                    group.addTask {
                        try await self.fetchUsers(chunk: chunk)
                    }
                }
                var usersByID: [String: User] = [:]
                for try await users in group {
                    usersByID.merge(users) { current, _ in current }
                }
                return usersByID
            }
        } catch {
            throw FirebaseErrorMapper.map(error)
        }
    }

    func updateUser(
        userID: String,
        nickname: String?,
        profileImage: String?,
        locationSharingScope: LocationSharingScope?,
        isNotificationEnabled: Bool?
    ) async throws -> User {
        var fields: [String: Any] = [:]
        if let nickname {
            fields["nickname"] = nickname
        }
        if let profileImage {
            fields["profileImage"] = profileImage
        }
        if let locationSharingScope {
            fields["locationSharingScope"] = UserDTO.value(from: locationSharingScope)
        }
        if let isNotificationEnabled {
            fields["isNotificationEnabled"] = isNotificationEnabled
        }

        if !fields.isEmpty {
            do {
                try await db.collection("users").document(userID).updateData(fields)
            } catch {
                throw FirebaseErrorMapper.map(error)
            }
        }
        return try await fetchUser(userID: userID)
    }

    func updateAppointmentNotification(userID: String, appointmentID: String, isEnabled: Bool) async throws {
        do {
            // 맵 전체가 아니라 해당 키만 바꿔 다른 약속의 설정을 덮어쓰지 않는다
            try await db.collection("users").document(userID).updateData([
                FieldPath(["appointmentsNotification", appointmentID]): isEnabled
            ])
        } catch {
            throw FirebaseErrorMapper.map(error)
        }
    }

    private func fetchUsers(chunk: [String]) async throws -> [String: User] {
        let snapshot = try await db.collection("users")
            .whereField(FieldPath.documentID(), in: chunk)
            .getDocuments()

        var usersByID: [String: User] = [:]
        for document in snapshot.documents {
            usersByID[document.documentID] = UserDTO(data: document.data())?.toDomain(id: document.documentID)
        }
        return usersByID
    }

}
