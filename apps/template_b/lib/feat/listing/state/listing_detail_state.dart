import '../data/models/listing_model.dart';

/// State class for listing detail screen
class ListingDetailState {
  final bool isLoading;
  final String? error;
  final ListingModel? listing;
  final bool isFavorited;

  /// True while a poll vote/retract request is in flight — the poll widget
  /// disables further taps until it clears.
  final bool isVoting;

  /// Whether [listing] is already in the device calendar. Null while the
  /// initial check is in flight — the add/remove calendar action stays
  /// hidden until this resolves, since flipping from "add" to "remove" a
  /// moment after showing "add" reads as a UI glitch.
  final bool? isInCalendar;

  /// True while an add/remove-from-calendar action is in flight, to
  /// prevent duplicate taps.
  final bool isCalendarBusy;

  ListingDetailState({
    this.isLoading = false,
    this.error,
    this.listing,
    this.isFavorited = false,
    this.isVoting = false,
    this.isInCalendar,
    this.isCalendarBusy = false,
  });

  ListingDetailState copyWith({
    bool? isLoading,
    String? error,
    ListingModel? listing,
    bool? isFavorited,
    bool? isVoting,
    bool? isInCalendar,
    bool? isCalendarBusy,
  }) {
    return ListingDetailState(
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
      listing: listing ?? this.listing,
      isFavorited: isFavorited ?? this.isFavorited,
      isVoting: isVoting ?? this.isVoting,
      isInCalendar: isInCalendar ?? this.isInCalendar,
      isCalendarBusy: isCalendarBusy ?? this.isCalendarBusy,
    );
  }

  bool get isEmpty => listing == null;
  bool get isNotEmpty => !isEmpty;
}
