// Provided 2026-12-02 Steven Troughton-Smith, High Caffeine Content. May freely be used for any purpose.

import Foundation

@_silgen_name("swift_callback_witness")
func callbackWitness()

@objc(SwiftHelloController)
public final class HelloController: NSObject {
    @objc public func greet() {
        callbackWitness()
    }
}
