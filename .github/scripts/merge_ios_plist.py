import plistlib
import sys


def main() -> None:
    if len(sys.argv) != 3:
        raise SystemExit("Usage: merge_ios_plist.py <base_plist> <target_plist>")

    base_path, target_path = sys.argv[1], sys.argv[2]
    with open(base_path, "rb") as f:
        base = plistlib.load(f)
    with open(target_path, "rb") as f:
        custom = plistlib.load(f)

    for key in (
        "CFBundleDisplayName",
        "NSPhotoLibraryUsageDescription",
        "NSCameraUsageDescription",
        "CFBundleURLTypes",
    ):
        if key in custom:
            base[key] = custom[key]

    base.setdefault(
        "NSMicrophoneUsageDescription",
        "Allow OpenCampus to access your microphone when recording videos.",
    )

    with open(target_path, "wb") as f:
        plistlib.dump(base, f)


if __name__ == "__main__":
    main()
