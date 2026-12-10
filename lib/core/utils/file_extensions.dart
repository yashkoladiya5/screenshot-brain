import 'dart:math';

/// Image extensions the app accepts for screenshot import.
const List<String> kAllowedImageExtensions = [
  'jpg',
  'jpeg',
  'png',
  'heic',
  'heif',
  'webp',
  'gif',
  'bmp',
  'tiff',
  'tif',
];

extension FileSizeExtensions on int {
  /// Converts a file size in bytes to a human-readable string.
  /// Example: 1024 -> "1.0 KB"
  ///
  /// When the rounded display would reach the next unit — `1048575` bytes
  /// is under 1 MB but renders as `1024.0 KB` at one decimal — the value is
  /// promoted, so the string never shows a full 1024 of one suffix.
  String toReadableFileSize({int decimals = 1}) {
    if (this <= 0) return "0 B";
    final safeDecimals = decimals.clamp(0, 20);

    const suffixes = ["B", "KB", "MB", "GB", "TB", "PB", "EB", "ZB", "YB"];
    var i = (log(this) / log(1024)).floor();

    // Fallback if i exceeds the suffix array length
    if (i >= suffixes.length) {
      i = suffixes.length - 1;
    }

    var size = this / pow(1024, i);

    // Rounding up to 1024 at the chosen precision means the number belongs
    // in the next unit (`1024.0 KB` -> `1.0 MB`). One promotion is enough:
    // the resized value sits just above 1.0.
    if (i < suffixes.length - 1 &&
        double.parse(size.toStringAsFixed(safeDecimals)) >= 1024) {
      i += 1;
      size = this / pow(1024, i);
    }

    return '${size.toStringAsFixed(safeDecimals)} ${suffixes[i]}';
  }

  /// Compact Indian-app style size: binary thresholds but short suffixes,
  /// e.g. 1536 -> "1.5 K", 5 * 1024 * 1024 -> "5.0 M". Bytes below 1 KB
  /// still render as "N B". Rounded values that would show `1024.0` promote
  /// to the next suffix, same as [toReadableFileSize].
  String toReadableFileSizeCompact() {
    if (this <= 0) return "0 B";

    const suffixes = ["B", "K", "M", "G", "T"];
    var i = (log(this) / log(1024)).floor();
    if (i >= suffixes.length) i = suffixes.length - 1;

    var size = this / pow(1024, i);
    if (i < suffixes.length - 1 &&
        double.parse(size.toStringAsFixed(1)) >= 1024) {
      i += 1;
      size = this / pow(1024, i);
    }

    return '${size.toStringAsFixed(1)} ${suffixes[i]}';
  }
}

extension FileSizeExtensionsInt on int {
  /// True when the byte count is a plausible image size for OCR work.
  /// Guards against 0-byte placeholders and absurd values from a bad stat.
  bool get isPlausibleImageSize => this > 0 && this <= 512 * 1024 * 1024;

  /// Bytes as a fraction of [total] in the 0..1 range, clamped so a caller
  /// can feed it straight into a progress indicator.
  double fractionOf(int total) {
    if (total <= 0 || this <= 0) return 0;
    final ratio = this / total;
    return ratio > 1 ? 1 : ratio;
  }
}

extension ScreenshotPathExtensions on String {
  /// Lower-cased file extension without the dot ('' when there is none).
  String get fileExtension {
    final base = split('/').last.split(r'\').last;
    final dot = base.lastIndexOf('.');
    if (dot <= 0 || dot == base.length - 1) return '';
    return base.substring(dot + 1).toLowerCase();
  }

  /// True when this path/filename carries an extension from
  /// [kAllowedImageExtensions] (case-insensitive).
  bool get isAllowedImageExtension =>
      kAllowedImageExtensions.contains(fileExtension);

  /// File name without directories, or '' for an empty path.
  String get baseFileName {
    final base = split('/').last.split(r'\').last;
    return base == '.' || base == '..' ? '' : base;
  }

  /// File name with the extension removed (`a/b/c.png` -> `c`).
  String get fileNameWithoutExtension {
    final base = baseFileName;
    final dot = base.lastIndexOf('.');
    return dot <= 0 ? base : base.substring(0, dot);
  }

  /// True when the path points at a hidden file (`.DS_Store`, `.thumb.png`).
  bool get isHiddenFile => baseFileName.startsWith('.');

  /// Directory portion of the path, or '' when there is none.
  ///
  /// Handles both separators so a Windows path pasted from a log still
  /// resolves: `a/b/c.png` -> `a/b`, `C:\tmp\x.png` -> `C:\tmp`, `x.png` -> ''.
  String get parentDirectory {
    final normalized = replaceAll(r'\', '/');
    final slash = normalized.lastIndexOf('/');
    return slash <= 0 ? '' : normalized.substring(0, slash);
  }

  /// A stable MIME-ish label for a screenshot path (`image/png`), or
  /// `unknown` for dotless names instead of an empty string.
  String get fileTypeLabel {
    final ext = fileExtension;
    return ext.isEmpty ? 'unknown' : 'image/$ext';
  }

  /// True when this path already ends with [extension] (case-insensitive,
  /// with or without a leading dot).
  bool endsWithExtension(String extension) {
    final wanted = extension.startsWith('.')
        ? extension.substring(1)
        : extension;
    return wanted.isNotEmpty && fileExtension == wanted.toLowerCase();
  }

  /// This path with its extension replaced by [newExtension].
  ///
  /// `photo.heic` -> `photo.jpg`; a dotless name simply gains the suffix.
  /// The replacement is normalized to a single leading dot.
  String withExtension(String newExtension) {
    final ext = newExtension.replaceFirst(RegExp(r'^\.+'), '');
    if (ext.isEmpty) return this;
    final base = baseFileName;
    final dot = base.lastIndexOf('.');
    final stem = dot <= 0 ? base : base.substring(0, dot);
    final parent = parentDirectory;
    final renamed = '$stem.$ext';
    return parent.isEmpty ? renamed : '$parent/$renamed';
  }

  /// A short, stable label for a file size in bytes (`1.2 MB`), or `—` when
  /// the size is unknown. Keeps list tiles from rendering `null`.
  String get readableSizeOrDash => isEmpty ? '—' : this;

  /// Makes a path-derived string safe to use as a local file name.
  /// Proven against traversal and separator tricks:
  /// * `../../../etc/passwd` -> `passwd`
  /// * leading `/`, backslashes, drive letters (`C:\tmp\x.png`) -> basename
  /// * null bytes and other control characters are stripped
  /// * reserved characters `:*?"<>|` become `_`; spaces are collapsed
  /// * leading/trailing dots are trimmed (no `..`, no `.hidden` surprises)
  /// * empty results fall back to `file`
  String get sanitizedFileName {
    // Strip null bytes / control chars first (they must not survive).
    var s = replaceAll(RegExp(r'[\x00-\x1F\x7F]'), '');
    // Normalize separators, then drop a Windows drive prefix (only when a
    // real path follows, so names like 'a:b.png' keep their colon).
    s = s.replaceAll(r'\', '/');
    s = s.replaceFirst(RegExp(r'^[A-Za-z]:(?=/)'), '');
    s = s.split('/').last;
    // Replace filesystem-hostile characters.
    s = s.replaceAll(RegExp(r'[:*?"<>|]'), '_');
    // Collapse whitespace runs to a single space.
    s = s.replaceAll(RegExp(r'\s+'), ' ').trim();
    // Strip leading/trailing dots so `..` and `.foo.` cannot escape or hide.
    s = s.replaceAll(RegExp(r'^\.+'), '').replaceAll(RegExp(r'\.+$'), '');
    if (s.isEmpty) s = 'file';
    return s;
  }

  /// Collision-free naming: inserts/increments a ` (N)` suffix before the
  /// extension. `img.png` -> `img (2).png`; `img (2).png` -> `img (3).png`.
  /// Dotless names and hidden-style names get the suffix appended directly.
  String get nextUniqueName {
    final name = sanitizedFileName;
    final dot = name.lastIndexOf('.');
    final hasExt = dot > 0 && dot != name.length - 1;
    final stem = hasExt ? name.substring(0, dot) : name;
    final ext = hasExt ? name.substring(dot) : '';

    final trailing = RegExp(r'^(.*?) \((\d+)\)$').firstMatch(stem);
    if (trailing != null) {
      // Digit runs past the int range (20+ digits — OCR'd reference numbers
      // do land inside parentheses in file names) make `int.parse` throw
      // FormatException and kill the save flow; an unparseable counter is
      // simply not a counter, so start the sequence at (2).
      final counter = int.tryParse(trailing.group(2)!);
      if (counter != null && counter < 0x7FFFFFFFFFFFFFFF) {
        return '${trailing.group(1)} (${counter + 1})$ext';
      }
    }
    return '$stem (2)$ext';
  }
}

extension ScreenshotBatchExtensions on List<String> {
  /// True when at least one entry is an image path the importer accepts.
  bool get hasSupportedImage => any((path) => path.isAllowedImageExtension);
}

/// Extra path helpers for grouping screenshots by capture source.
extension ScreenshotSourcePath on String {
  /// The immediate parent folder name (`Screenshots` in
  /// `/storage/.../Screenshots/IMG_1.png`), or an empty string.
  String get parentFolderName {
    final normalized = replaceAll(r'\', '/');
    final parts = normalized.split('/');
    return parts.length >= 2 ? parts[parts.length - 2] : '';
  }

  /// True when the path looks like a synthetic/edited copy rather than a
  /// device capture (`-edited`, `(1)` suffixes).
  bool get isLikelyEditedCopy {
    final base = baseFileName.toLowerCase();
    return base.contains('-edited') ||
        RegExp(r'\(\d+\)\.[^.]*$').hasMatch(base);
  }

  /// A short path label for diagnostics: the last two segments joined.
  String get trailingPathLabel {
    final parts = replaceAll(r'\', '/').split('/')
      ..removeWhere((part) => part.isEmpty);
    if (parts.isEmpty) return '';
    if (parts.length == 1) return parts.first;
    return '${parts[parts.length - 2]}/${parts.last}';
  }
}
