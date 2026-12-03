/// Navigation primitives: route path constants, typed param codecs and the
/// context-free [AppNavigator] port.
///
/// NO feature/screen imports by rule — this breaks the app→nav→screen cycle.
/// The GoRouter tree itself is assembled in the root app until enough screens
/// live in feature modules that the root no longer imports screen widgets.
library;

export 'src/app_navigator.dart';
export 'src/param_codec.dart';
export 'src/routes.dart';
