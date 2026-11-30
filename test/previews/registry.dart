import 'entries/feature_previews.dart';
import 'entries/shared_ui_previews.dart';
import 'preview_entry.dart';

/// Every preview in the gallery, in display order.
///
/// To preview a screen, add one entry here (or in a new file under `entries/`
/// and spread it in). See docs/PREVIEWS.md.
final List<PreviewEntry> previewEntries = [
  ...sharedUiPreviews,
  ...featurePreviews,
];
