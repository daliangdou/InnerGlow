import IOKit

/// Read-only, on-demand system power estimate for Macs with an SMC PSTR sensor.
/// Keep an instance only while the power view is visible. No timer or subprocess.
final class PowerMeter {
    private let connection: io_connect_t

    init?() {
        let service = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("AppleSMC"))
        guard service != IO_OBJECT_NULL else { return nil }
        defer { IOObjectRelease(service) }

        var port = io_connect_t()
        guard IOServiceOpen(service, mach_task_self_, 0, &port) == KERN_SUCCESS else { return nil }
        guard Self.query(port, .readKeyInfo) != nil else {
            IOServiceClose(port)
            return nil
        }
        connection = port
    }

    deinit { IOServiceClose(connection) }

    /// A missing or unsupported sensor, or a failed sample, yields nil.
    func readWatts() -> Double? {
        guard let bits = Self.query(connection, .readBytes) else { return nil }
        let watts = Float(bitPattern: bits)
        guard watts.isFinite, watts > 0 else { return nil }
        return Double(watts)
    }

    private enum Command: UInt8 {
        case readKeyInfo = 9
        case readBytes = 5
    }

    // The AppleSMC user client is undocumented. Use explicit ABI offsets so
    // Swift struct packing cannot change the layout. Reject unknown formats.
    private enum Packet {
        static let size = 80
        static let key = 0
        static let dataSize = 28
        static let dataType = 32
        static let result = 40
        static let command = 42
        static let payload = 48
    }

    private static func query(_ port: io_connect_t, _ command: Command) -> UInt32? {
        let count = Packet.size
        return withUnsafeTemporaryAllocation(byteCount: 2 * count, alignment: 8) { buffer in
            guard let input = buffer.baseAddress else { return nil }
            let output = input.advanced(by: count)
            buffer.initializeMemory(as: UInt8.self, repeating: 0)
            input.storeBytes(of: UInt32(0x5053_5452), toByteOffset: Packet.key, as: UInt32.self)  // PSTR
            input.storeBytes(of: command.rawValue, toByteOffset: Packet.command, as: UInt8.self)
            if command == .readBytes {
                input.storeBytes(of: UInt32(4), toByteOffset: Packet.dataSize, as: UInt32.self)
            }

            var length = count
            guard IOConnectCallStructMethod(port, 2, input, count, output, &length) == KERN_SUCCESS,
                length == count,
                output.load(fromByteOffset: Packet.result, as: UInt8.self) == 0
            else { return nil }
            switch command {
            case .readKeyInfo:
                let size = output.load(fromByteOffset: Packet.dataSize, as: UInt32.self)
                let type = output.load(fromByteOffset: Packet.dataType, as: UInt32.self)
                return size == 4 && type == 0x666C_7420 ? size : nil  // "flt "
            case .readBytes:
                return output.load(fromByteOffset: Packet.payload, as: UInt32.self)
            }
        }
    }
}
