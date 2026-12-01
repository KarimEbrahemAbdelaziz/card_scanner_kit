#
# CocoaPods spec for the iOS implementation of card_scanner_plus.
# The same sources are also exposed through Swift Package Manager
# (card_scanner_plus_ios/Package.swift). Keep both in sync.
#
Pod::Spec.new do |s|
  s.name             = 'card_scanner_plus_ios'
  s.version          = '0.1.0'
  s.summary          = 'iOS implementation of the card_scanner_plus Flutter plugin.'
  s.description      = <<-DESC
On-device payment card scanning: AVFoundation camera rendered into a Flutter
texture, with Apple Vision text recognition. No network access.
                       DESC
  # Local-only plugin (not published), so there is no public homepage.
  s.homepage         = 'http://example.com'
  s.license          = { :type => 'MIT' }
  s.author           = 'Karim Ebrahem'
  s.source           = { :path => '.' }
  s.source_files     = 'card_scanner_plus_ios/Sources/card_scanner_plus_ios/**/*.swift'
  s.resource_bundles = {
    'card_scanner_plus_ios_privacy' => ['card_scanner_plus_ios/Sources/card_scanner_plus_ios/PrivacyInfo.xcprivacy']
  }
  s.dependency 'Flutter'
  s.frameworks       = 'AVFoundation', 'CoreMedia', 'CoreVideo', 'ImageIO', 'Vision'

  # Minimum deployment target. Keep in sync with Package.swift and the example app.
  s.platform         = :ios, '15.1'

  # Flutter.framework does not contain an i386 slice.
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES', 'EXCLUDED_ARCHS[sdk=iphonesimulator*]' => 'i386' }
  s.swift_version    = '5.0'
end
