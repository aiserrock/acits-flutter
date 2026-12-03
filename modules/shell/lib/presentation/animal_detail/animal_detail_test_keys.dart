import 'package:flutter/widgets.dart';

/// Keys of the animal card that tests address: its tabs are icons without text.
/// Shared by the screen and the Patrol scenarios, like `AuthTestKeys`.
abstract final class AnimalDetailTestKeys {
  static const info = Key('animalDetailTabInfo');
  static const prescriptions = Key('animalDetailTabPrescriptions');
  static const curator = Key('animalDetailTabCurator');
  static const applicant = Key('animalDetailTabApplicant');
  static const comments = Key('animalDetailTabComments');

  /// In the order of the segmented control.
  static const tabs = [info, prescriptions, curator, applicant, comments];
}
