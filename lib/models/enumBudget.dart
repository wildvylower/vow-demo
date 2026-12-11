enum budgetStatus { DP, paid, pending }

enum filterBudget { noFilter, DP, paid, pending }


enum Category {
  venue,
  mc,
  music_entertainment,
  mua,
  attire,
  decoration,
  photo_video,
  soundsystem_lightning,
  equipment,
  effect,
  photobooth,
  wedding_cake,
  catering,
  wedding_organizer,
  wedding_car,
  souvenir,
  kamar_hotel,
  others,
}

String getStatusText(budgetStatus option) => option.name.toUpperCase();

String getCategoryUIText(Category option) {
  switch (option) {
    case Category.music_entertainment:
      return 'MUSIC & ENTERTAINMENT';
    case Category.photo_video:
      return 'PHOTO - VIDEO';
    case Category.soundsystem_lightning:
      return 'SOUNDSYSTEM - LIGHTNING';
    case Category.wedding_organizer:
      return 'WEDDING ORGANIZER';
    case Category.wedding_car:
      return 'WEDDING CAR';
    case Category.kamar_hotel:
      return 'KAMAR HOTEL';
    case Category.wedding_cake:
      return 'WEDDING CAKE';
    default:
      return option.name.toUpperCase();
  }
}

String getCategoryDBValue(Category option) {
  switch (option) {
    case Category.music_entertainment:
      return 'MUSIC_ENTERTAINMENT';
    case Category.photo_video:
      return 'PHOTO_VIDEO';
    case Category.soundsystem_lightning:
      return 'SOUNDSYSTEM_LIGHTNING';
    case Category.wedding_organizer:
      return 'WEDDING_ORGANIZER';
    case Category.wedding_car:
      return 'WEDDING_CAR';
    case Category.kamar_hotel:
      return 'KAMAR_HOTEL';
    case Category.wedding_cake:
      return 'WEDDING_CAKE';
    default:
      return option.name.toUpperCase();
  }
}

String getFilterText(filterBudget option) {
  switch (option) {
    case filterBudget.noFilter:
      return 'Filter : No Filter';
    case filterBudget.DP:
      return 'Filter : DP';
    case filterBudget.paid:
      return 'Filter : Paid';
    case filterBudget.pending:
      return 'Filter : Pending';
  }
}
