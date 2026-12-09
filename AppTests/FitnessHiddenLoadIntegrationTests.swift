import CryptoKit
import FitnessCore
import XCTest
@testable import ios_xq_finance_app

@MainActor
final class FitnessHiddenLoadIntegrationTests: XCTestCase {
    func testHiddenDefaultDoesNotInvokeFitnessLoaderOrMutateStoreOnDisk() throws {
        try assertLoaderAndStoreBehavior(
            isFitnessEnabled: false,
            modelBuildCount: 2,
            expectedLoaderCalls: 0
        )
    }

    func testEnabledFlagsLoadFitnessWithoutMutatingSeededFiles() throws {
        try assertLoaderAndStoreBehavior(
            isFitnessEnabled: true,
            modelBuildCount: 1,
            expectedLoaderCalls: 1
        )
    }

    private func assertLoaderAndStoreBehavior(
        isFitnessEnabled: Bool,
        modelBuildCount: Int,
        expectedLoaderCalls: Int
    ) throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)

        let seed = FitnessSnapshot(
            routines: [
                Routine(
                    id: UUID(),
                    name: "Seed Routine",
                    notes: nil,
                    days: [],
                    snapshots: []
                )
            ]
        )
        let persistence = JSONFitnessPersistence(directory: directory)
        try persistence.save(seed)

        let hashesBefore = try fileHashes(in: directory)
        let modificationBefore = try fileModificationTimes(in: directory)

        var fitnessLoaderCalls = 0
        let container = AppDependencyContainer(
            financeLoader: { .failed("unused") },
            fitnessLoader: {
                fitnessLoaderCalls += 1
                do {
                    return .loaded(try FitnessStore(persistence: persistence))
                } catch {
                    return .failed(error.localizedDescription)
                }
            },
            featureFlags: AppFeatureFlags(isFitnessEnabled: isFitnessEnabled)
        )

        for _ in 0..<modelBuildCount {
            _ = container.makeSuperAppModel()
        }

        XCTAssertEqual(fitnessLoaderCalls, expectedLoaderCalls)

        let hashesAfter = try fileHashes(in: directory)
        let modificationAfter = try fileModificationTimes(in: directory)
        XCTAssertEqual(hashesBefore, hashesAfter)
        XCTAssertEqual(modificationBefore, modificationAfter)
    }

    private func fileHashes(in directory: URL) throws -> [String: String] {
        let names = ["fitness.json", "fitness-recovery.json"]
        var hashes: [String: String] = [:]
        for name in names {
            let url = directory.appendingPathComponent(name)
            let data = try Data(contentsOf: url)
            hashes[name] = SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
        }
        return hashes
    }

    private func fileModificationTimes(in directory: URL) throws -> [String: Date] {
        let names = ["fitness.json", "fitness-recovery.json"]
        var times: [String: Date] = [:]
        for name in names {
            let url = directory.appendingPathComponent(name)
            let attributes = try FileManager.default.attributesOfItem(atPath: url.path)
            times[name] = attributes[.modificationDate] as? Date
        }
        return times
    }
}