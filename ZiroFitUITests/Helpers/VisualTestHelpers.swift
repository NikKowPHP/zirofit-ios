import XCTest
import iOSSnapshotTestCase

class VisualTestBase: FBSnapshotTestCase {
    var app: XCUIApplication!
    var deviceConfig: DeviceConfig!
    
    override func setUp() {
        super.setUp()
        
        // Configure snapshot test
        recordMode = false // Set to true to record new reference images
        fileNameOptions = [.device, .OS, .screenSize, .screenScale]
        
        // Initialize app
        app = XCUIApplication()
        app.launchArguments = ["-UITests", "-DisableAnimations"]
        
        // Configure device settings
        deviceConfig = DeviceConfig(
            name: UIDevice.current.name,
            systemVersion: UIDevice.current.systemVersion,
            screenSize: UIScreen.main.bounds.size,
            scale: UIScreen.main.scale
        )
    }
    
    // MARK: - Snapshot Helpers
    
    func verifyView(_ view: XCUIElement, identifier: String = "", file: StaticString = #file, line: UInt = #line) {
        let screenshot = view.screenshot()
        let image = XCUIDevice.shared.orientation.isPortrait ? screenshot.image : screenshot.image.rotatedBy90Degrees()
        
        let deviceName = deviceConfig.name.replacingOccurrences(of: " ", with: "_")
        let version = ProcessInfo.processInfo.operatingSystemVersion
        let versionString = "\(version.majorVersion)_\(version.minorVersion)_\(version.patchVersion)"
        
        let identifier = [identifier, deviceName, "iOS-\(versionString)"]
            .filter { !$0.isEmpty }
            .joined(separator: "_")
        
        FBSnapshotVerifyView(
            UIImageView(image: image),
            identifier: identifier,
            perPixelTolerance: 0.1,
            overallTolerance: 0.01,
            file: file,
            line: line
        )
    }
    
    func verifyScreen(name: String, file: StaticString = #file, line: UInt = #line) {
        let screenshot = XCUIScreen.main.screenshot()
        let image = XCUIDevice.shared.orientation.isPortrait ? screenshot.image : screenshot.image.rotatedBy90Degrees()
        
        FBSnapshotVerifyView(
            UIImageView(image: image),
            identifier: name,
            perPixelTolerance: 0.1,
            overallTolerance: 0.01,
            file: file,
            line: line
        )
    }
    
    // MARK: - Device Configuration
    
    struct DeviceConfig {
        let name: String
        let systemVersion: String
        let screenSize: CGSize
        let scale: CGFloat
    }
}

// MARK: - Image Helpers

extension UIImage {
    func rotatedBy90Degrees() -> UIImage {
        let radians = CGFloat.pi / 2
        let newSize = CGSize(width: size.height, height: size.width)
        
        UIGraphicsBeginImageContextWithOptions(newSize, false, scale)
        let context = UIGraphicsGetCurrentContext()!
        
        // Move the origin to the middle of the image so we will rotate and scale around the center.
        context.translateBy(x: newSize.width / 2, y: newSize.height / 2)
        
        // Rotate the image context
        context.rotate(by: radians)
        
        // Now, draw the rotated/scaled image into the context
        self.draw(in: CGRect(
            x: -size.width / 2,
            y: -size.height / 2,
            width: size.width,
            height: size.height
        ))
        
        let newImage = UIGraphicsGetImageFromCurrentImageContext()!
        UIGraphicsEndImageContext()
        
        return newImage
    }
}

// MARK: - FBSnapshotTestCase Configuration

extension FBSnapshotTestCase {
    func setRecordMode(_ record: Bool, suffixes: NSOrderedSet = FBSnapshotTestCaseDefaultSuffixes()) {
        recordMode = record
        fileNameOptions = [.device, .OS, .screenSize, .screenScale]
        
        if let suffixes = suffixes as? Set<String> {
            self.suffixes = suffixes
        }
    }
}
