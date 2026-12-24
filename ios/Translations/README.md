# Simplified Chinese review files

These resources are intentionally **outside** the app target. Do not enable
Simplified Chinese until OpenCine #576 is merged, the OpenCine pin includes
it, and a second native speaker has checked the permission, consent and
privacy text. Keep the spoken Camera commands in English.

For the final opt-in, move `Localizable.xcstrings` and `zh-Hans.lproj` into
`ios/OpenPocketCine/Resources/` (merge the catalog if one exists by then).
Regenerate the Xcode project, verify the shipped languages and recheck
English and Simplified Chinese on iPhone and iPad. The app catalog covers
app lookups only; shared monitor and settings text belongs in OpenCine.
