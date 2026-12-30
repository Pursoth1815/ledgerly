/// Where did I park (Phase 13, part 1, mockups 33 to 33d, ADR 0025). Public
/// file of the feature.
///
/// `app/` opens [showParkedSheet] from the + sheet's Parked here tile, and
/// passes Today its [ParkedCard]. Android only: the tile is hidden on iOS.
library;

export 'presentation/parked_card.dart' show ParkedCard;
export 'presentation/parked_sheet.dart' show showParkedSheet;
