//
// FolderRepositoryTests.swift
// Proton Pass - Created on 12/11/2026.
// Copyright (c) 2026 Proton Technologies AG
//
// This file is part of Proton Pass.
//
// Proton Pass is free software: you can redistribute it and/or modify
// it under the terms of the GNU General Public License as published by
// the Free Software Foundation, either version 3 of the License, or
// (at your option) any later version.
//
// Proton Pass is distributed in the hope that it will be useful,
// but WITHOUT ANY WARRANTY; without even the implied warranty of
// MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
// GNU General Public License for more details.
//
// You should have received a copy of the GNU General Public License
// along with Proton Pass. If not, see https://www.gnu.org/licenses/.
//

@testable import Client
import ClientMocks
import CoreMocks
import Entities
import ProtonCoreNetworking
import Testing

@Suite(.tags(.repository))
struct FolderRepositoryTests {
    let passKeyManager = PassKeyManagerProtocolMock()
    let symmetricKeyProviderFactory = SymmetricKeyProviderMockFactory()

    init() {
        symmetricKeyProviderFactory.setUp()
        // Ends the refresh once the fetched folders reach key decryption, which is all these tests check
        passKeyManager.decryptAndStoreFolderKeysUserIdShareIdFoldersThrowableError7 = StopAfterKeyDecryption()
    }

    @Test(arguments: [PassApiError.disabledShare, .itemDoesNotExist])
    func `a gone folder is skipped and the others are decrypted together`(code: PassApiError) async throws {
        let parent = Folder.make(id: "Parent", parentId: nil)
        let child = Folder.make(id: "Child", parentId: "Parent")
        let sut = makeSut(remoteFolders: [parent, child], missingFolderError: apiError(code))

        await #expect(throws: StopAfterKeyDecryption.self) {
            try await sut.refreshFolders(userId: "User", foldersIds: [FolderEvent(shareID: "Share", folderID: "Child"),
                                                                      FolderEvent(shareID: "Share", folderID: "Gone"),
                                                                      FolderEvent(shareID: "Share", folderID: "Parent")])
        }

        #expect(passKeyManager.invokedDecryptAndStoreFolderKeysCount == 1)
        let decryptedFolders = try #require(passKeyManager.invokedDecryptAndStoreFolderKeysParameters?.folders)
        #expect(Set(decryptedFolders.map(\.id)) == ["Parent", "Child"])
    }

    @Test func `any other folder fetch error fails the refresh`() async throws {
        let sut = makeSut(remoteFolders: [], missingFolderError: apiError(.notAllowed))

        await #expect(throws: ResponseError.self) {
            try await sut.refreshFolders(userId: "User", foldersIds: [FolderEvent(shareID: "Share", folderID: "Broken")])
        }
        #expect(!passKeyManager.invokedDecryptAndStoreFolderKeysfunction)
    }
}

private extension FolderRepositoryTests {
    func makeSut(remoteFolders: [Folder], missingFolderError: ResponseError) -> FolderRepository {
        FolderRepository(remoteDatasource: RemoteFolderDatasourceFake(folders: remoteFolders,
                                                                      missingFolderError: missingFolderError),
                         localDatasource: LocalFolderDatasourceProtocolMock(),
                         symmetricKeyProvider: symmetricKeyProviderFactory.getProvider(),
                         passKeyManager: passKeyManager,
                         logManager: LogManagerProtocolMock())
    }
}

private struct StopAfterKeyDecryption: Error {}

private struct UnusedInTests: Error {}

/// The generated mock returns one stubbed folder for every call, these tests need a per-folder answer
private struct RemoteFolderDatasourceFake: RemoteFolderDatasourceProtocol {
    let folders: [Folder]
    let missingFolderError: ResponseError

    func getFolder(userId: String, shareId: String, folderId: String) async throws -> Folder {
        guard let folder = folders.first(where: { $0.id == folderId }) else { throw missingFolderError }
        return folder
    }

    func getFolders(userId: String, shareId: String, sinceToken: String?, pageSize: Int) async throws
        -> PaginatedFolders { throw UnusedInTests() }

    func create(userId: String, shareId: String, request: CreateFolderRequest) async throws -> Folder {
        throw UnusedInTests()
    }

    func delete(userId: String, shareId: String, folderIds: [String]) async throws { throw UnusedInTests() }

    func update(userId: String, shareId: String, folderId: String, request: UpdateFolderRequest) async throws
        -> Folder { throw UnusedInTests() }

    func move(userId: String, shareId: String, folderId: String, request: MoveFolderRequest) async throws
        -> Folder { throw UnusedInTests() }
}

private extension Folder {
    static func make(id: String, parentId: String?) -> Folder {
        .init(vaultID: "Vault",
              folderID: id,
              parentFolderID: parentId,
              keyRotation: 1,
              folderKey: "",
              contentFormatVersion: 1,
              content: "")
    }
}

private func apiError(_ code: PassApiError) -> ResponseError {
    .init(httpCode: nil,
          responseCode: code.rawValue,
          userFacingMessage: nil,
          underlyingError: nil)
}
