// KenalEkycNfcDependencies
//
// This target makes Swift Package Manager link the libraries the KenalEkycNfc
// binary needs (NFCPassportReader, which brings OpenSSL) into your app.
// Import KenalEkyc in your code, not this module. Nothing here needs calling.
import KenalEkycNfc

/// Keeps the passport chip engine in your app. KenalEkycNfc is a static library, and
/// the linker keeps only the parts something refers to. KenalEkyc finds the engine by
/// name at run time, so this reference is what keeps it. Never called.
public func _kenalEkycNfcLinkAnchor() {
    KenalEkycNfc.enable()
}
