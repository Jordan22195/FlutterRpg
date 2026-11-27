import '../catalogs/entities/entities.dart';
import '../catalogs/zones/zones.dart';

/// Opens an entity's own screen from anywhere, a dialog included.
///
/// A dialog sits on the root navigator, above the shell, so it can't reach
/// the map tab's navigator the entity screens live in. The shell registers
/// itself here ([attach]) and does the opening; this is provided above the
/// app so a dialog can find it.
class EntityOpener {
  void Function(EntityId entity, ZoneId zone)? _handler;

  /// Called by the shell while it is up.
  void attach(void Function(EntityId entity, ZoneId zone) handler) =>
      _handler = handler;

  /// Called by the shell as it goes, with the handler it attached.
  void detach(void Function(EntityId entity, ZoneId zone) handler) {
    if (identical(_handler, handler)) _handler = null;
  }

  /// Whether a shell is up to open screens in.
  bool get canOpen => _handler != null;

  /// Closes any dialogs and opens [entity]'s screen in [zone]. False when
  /// there is no shell to open it in.
  bool open(EntityId entity, ZoneId zone) {
    final handler = _handler;
    if (handler == null) return false;
    handler(entity, zone);
    return true;
  }
}
