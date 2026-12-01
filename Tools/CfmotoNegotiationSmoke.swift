import Foundation

func cfmotoNegotiationSmoke() throws {
    func body(_ width: UInt16, _ height: UInt16, _ fps: UInt32 = 30, _ codec: UInt32 = 2) -> Data {
        var data = Data(); data.appendLE(width); data.appendLE(height); data.appendLE(fps); data.appendLE(codec); return data
    }
    let five = try PxcConnection.validatedMediaSize(body(800, 386))
    precondition(five.width == 800 && five.height == 386 && five.fps == 30)
    let zeroFive = try PxcConnection.captureConfiguration(body(800, 386, 0))
    precondition(zeroFive.size.fps == 25 && zeroFive.size.height == 386)
    let six = try PxcConnection.validatedMediaSize(body(1024, 515))
    precondition(six.width == 1024 && six.height == 516)
    let zero = try PxcConnection.captureConfiguration(body(1024, 515, 0))
    precondition(zero.size.fps == 30 && zero.size.height == 516)
    let otherEncoder = try PxcConnection.captureConfiguration(body(1024, 515, 30, 1))
    precondition(otherEncoder.encoder == 1)
    let defaultEncoder = try PxcConnection.captureConfiguration(body(800, 386, 30, 0))
    precondition(defaultEncoder.encoder == 2)
    let short = try PxcConnection.captureConfiguration(Data(body(800, 386).prefix(4)))
    precondition(short.size.width == 800 && short.size.height == 386 && short.size.fps == 25 && short.encoder == 2)
    let unusualFPS = try PxcConnection.captureConfiguration(body(800, 386, UInt32.max))
    precondition(unusualFPS.size.fps == 25)
    // Captured 376-byte CONFIG_CAPTURE prefix from Sundiro Honda NS150GX (2025) SDH-C6B6A8: 800x350, fps=0, encoder=2, ext=0.
    let ns150gxHeader = Data([0x20, 0x03, 0x5e, 0x01, 0, 0, 0, 0, 2, 0, 0, 0, 2, 0, 0, 0]
        + Array(repeating: 0, count: 16) + Array(repeating: 0x41, count: 344))
    let ns150gx = try PxcConnection.captureConfiguration(ns150gxHeader)
    precondition(ns150gx.size == .init(width: 800, height: 350, fps: 30) && ns150gx.encoder == 2 && ns150gx.extensionFlag == 0)
    // NS150GX (2026) 7" TFT widens capture safety bounds while standard remains capped at 1920x1080.
    let ns150gx26Wide = try PxcConnection.captureConfiguration(body(2048, 1200, 30), maxWidth: PxcConnection.Variant.ns150gx26.maxCaptureWidth, maxHeight: PxcConnection.Variant.ns150gx26.maxCaptureHeight)
    precondition(ns150gx26Wide.size == .init(width: 2048, height: 1200, fps: 30))
    precondition(PxcConnection.Variant.ns150gx26.isSundiroHonda && !PxcConnection.Variant.ns150gx26.skipsMDNS && PxcConnection.Variant.ns150gx25.skipsMDNS)
    precondition(PxcConnection.shouldAutoAckControl(0x00010040) && PxcConnection.shouldAutoAckControl(0x00010490))
    precondition(!PxcConnection.shouldAutoAckControl(0x00010041) && !PxcConnection.shouldAutoAckControl(0x00030040))
    precondition(!PxcConnection.shouldAutoAckControl(0x60000010) && !PxcConnection.shouldAutoAckControl(0x80000010))
    let timeJSON = try TailingProtocol.object(try PxcConnection.timePayload(now: Date(timeIntervalSince1970: 1_700_000_000), timeZone: TimeZone(secondsFromGMT: 28_800)!))
    precondition((timeJSON["time"] as? Int64) == 1_700_000_000_000 || (timeJSON["time"] as? Int) == 1_700_000_000_000)
    precondition((timeJSON["dateTime"] as? String)?.isEmpty == false)
    for invalid in [Data(), Data([0, 4, 0]), body(0, 480), body(2048, 1080), body(65535, 480), body(800, 0)] {
        do { _ = try PxcConnection.validatedMediaSize(invalid); fatalError("Accepted invalid PXC media configuration") }
        catch TailingError.protocolFailure { }
    }
    print("PASS: 春风媒体配置长度、尺寸、默认帧率、短配置、编码字段兼容与尺寸安全边界")
}

func zeehoAE6SizeSmoke() throws {
    for height in [480, 488] {
        let size = try Zeeho62MediaSize.negotiate(width: 1024, height: height)
        precondition(size == .standard)
    }
    let ae6 = try Zeeho62MediaSize.negotiate(width: 1024, height: 484)
    precondition(ae6.width == 1024 && ae6.height == 484)
    for (width, height) in [(1024, 515), (1024, 483), (800, 484), (0, 484)] {
        do { _ = try Zeeho62MediaSize.negotiate(width: width, height: height); fatalError("Unsupported legacy size accepted") }
        catch TailingError.protocolFailure { }
    }
    print("PASS: AE6 native 1024×484; old 480/488 mapping; spring/odd sizes isolated")
}
