/// Route paths owned by the fields feature. My field lives under the More tab so it keeps the
/// navigation bar (its parent route is MoreRoutes.root).
abstract final class FieldsRoutes {
  static const String myFieldSegment = 'field';
  static const String myField = '/more/$myFieldSegment';
}
