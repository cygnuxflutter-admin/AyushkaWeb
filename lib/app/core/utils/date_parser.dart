/// Parses a date from an API payload into the device's local time.
///
/// The backend returns UTC timestamps, which must be converted before they are
/// formatted, otherwise days and times are displayed shifted by the UTC offset.
DateTime? parseApiDate(dynamic value) {
  if (value == null) return null;
  if (value is DateTime) return value.toLocal();
  return DateTime.tryParse(value.toString())?.toLocal();
}
