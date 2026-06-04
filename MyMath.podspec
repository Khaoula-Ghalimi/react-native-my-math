require "json"

package = JSON.parse(File.read(File.join(__dir__, "package.json")))

Pod::Spec.new do |s|
  s.name         = "MyMath"
  s.version      = package["version"]
  s.summary      = package["description"]
  s.homepage     = package["homepage"]
  s.license      = package["license"]
  s.authors      = package["author"]

  s.platforms    = { :ios => min_ios_version_supported, :visionos => 1.0 }
  s.source       = { :git => "https://github.com/khaoula-ghalimi/react-native-my-math.git", :tag => "#{s.version}" }

  s.static_framework = true

  s.source_files = [
    "ios/**/*.{swift}",
    "ios/**/*.{m,mm}",
    "cpp/**/*.{hpp,cpp}",
  ]

  s.resource_bundles = {
    'MyMathResources' => [
      'ios/Models/*.tflite',
      'Models/*.tflite'
    ]
  }

  load 'nitrogen/generated/ios/MyMath+autolinking.rb'
  add_nitrogen_files(s)

  s.dependency 'React-jsi'
  s.dependency 'React-callinvoker'
  s.dependency 'TensorFlowLiteSwift'
  s.dependency 'react-native-vision-camera'

  install_modules_dependencies(s)
end