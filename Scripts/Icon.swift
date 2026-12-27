// Pack the native PNG representations directly into an ICNS container.
import Foundation
import ImageIO

let entries = [
  ("icp4", "16x16"), ("icp5", "32x32"), ("ic07", "128x128"),
  ("ic08", "256x256"), ("ic09", "512x512"), ("ic10", "512x512@2x"),
  ("ic11", "16x16@2x"), ("ic12", "32x32@2x"), ("ic13", "128x128@2x"),
  ("ic14", "256x256@2x"),
]
func chunk(_ id: String, _ bytes: Data) -> Data {
  var size = UInt32(bytes.count + 8).bigEndian
  return Data(id.utf8) + withUnsafeBytes(of: &size) { Data($0) } + bytes
}
var content = Data()
for (id, label) in entries {
  let url = URL(fileURLWithPath: ".build/Moonwake.iconset/icon_" + label + ".png")
  content += chunk(id, try Data(contentsOf: url))
}
let icon = chunk("icns", content)
guard let image = CGImageSourceCreateWithData(icon as CFData, nil),
  CGImageSourceGetCount(image) >= 5,
  CGImageSourceCreateImageAtIndex(image, 0, nil) != nil
else { exit(2) }
try icon.write(to: URL(fileURLWithPath: ".build/Moonwake.icns"), options: .atomic)
