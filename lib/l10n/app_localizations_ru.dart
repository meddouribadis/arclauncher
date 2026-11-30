// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get aboutFlauncher => 'Об Arc Launcher';

  @override
  String get addCategory => 'Добавить категорию';

  @override
  String get addSection => 'Добавить раздел';

  @override
  String get alphabetical => 'По алфавиту';

  @override
  String get heroBackdropQuality => 'Hero backdrop quality';

  @override
  String get heroBackdropQualityFull => 'Full';

  @override
  String get heroBackdropQualityFullDescription =>
      'Sharp backdrop, highest memory and resume cost';

  @override
  String get heroBackdropQualityBalanced => 'Balanced (recommended)';

  @override
  String get heroBackdropQualityBalancedDescription =>
      'Half resolution: visually identical on TV, 4x smaller textures';

  @override
  String get heroBackdropQualityPerformance => 'Performance';

  @override
  String get heroBackdropQualityPerformanceDescription =>
      'Quarter resolution: smallest memory footprint';

  @override
  String get wallpaperDynamicSources => 'Dynamic sources';

  @override
  String get wallpaperSourceActive => 'Active';

  @override
  String get appCardHighlightAnimation => 'Анимация выделения плиток';

  @override
  String get showFocusBorders => 'Показывать рамку выделения';

  @override
  String get focusBorderThickness => 'Толщина рамки';

  @override
  String get focusBorderThin => 'Тонкая (1,0 dp)';

  @override
  String get focusBorderDefault => 'Обычная (1,5 dp)';

  @override
  String get focusBorderMedium => 'Средняя (2,0 dp)';

  @override
  String get focusBorderBold => 'Толстая (3,0 dp)';

  @override
  String get appInfo => 'Сведения о приложении';

  @override
  String get appKeyClick => 'Звук нажатий';

  @override
  String get appearanceSettings => 'Оформление';

  @override
  String get backgroundBlur => 'Размытие фона';

  @override
  String get dockBlur => 'Размытие панели избранного';

  @override
  String get dockDarkBackground => 'Тёмная подложка избранного';

  @override
  String get dockShadow => 'Тень панели избранного';

  @override
  String get applications => 'Приложения';

  @override
  String get autoHideAppBar => 'Автоматически скрывать строку состояния';

  @override
  String get hideStatusBarInGrid => 'Скрывать строку состояния в сетке';

  @override
  String get browseFiles => 'Browse files';

  @override
  String get wallpaperProviderSettings => 'Provider settings';

  @override
  String get wallpaperPluginsNone => 'None';

  @override
  String get wallpaperPlugins => 'Wallpaper plugins';

  @override
  String get noWallpaperPlugins => 'No wallpaper plugins installed';

  @override
  String get backButtonAction => 'Действие кнопки «Назад»';

  @override
  String get category => 'Категория';

  @override
  String get categories => 'Категории';

  @override
  String get columnCount => 'Число столбцов';

  @override
  String get date => 'Дата';

  @override
  String get dateAndTimeFormat => 'Формат даты и времени';

  @override
  String get delete => 'Удалить';

  @override
  String get dialogOptionBackButtonActionDoNothing => 'Ничего не делать';

  @override
  String get dialogOptionBackButtonActionShowScreensaver => 'Показать заставку';

  @override
  String get dialogOptionBackButtonActionShowClock => 'Показать часы';

  @override
  String get dialogTextNoFileExplorer => 'Файловый менеджер не найден';

  @override
  String get dialogTitleBackButtonAction => 'Действие кнопки «Назад»';

  @override
  String disambiguateCategoryTitle(String title) {
    return '$title (категория)';
  }

  @override
  String formattedDate(String dateString) {
    return 'Пример даты: $dateString';
  }

  @override
  String formattedTime(String timeString) {
    return 'Пример времени: $timeString';
  }

  @override
  String get gradient => 'Градиент';

  @override
  String get favoriteApps => 'Избранные приложения';

  @override
  String get grid => 'Сетка';

  @override
  String get height => 'Высота';

  @override
  String get hide => 'Скрыть';

  @override
  String get hiddenApplications => 'Скрытые приложения';

  @override
  String get launcherSections => 'Разделы лаунчера';

  @override
  String get layout => 'Раскладка';

  @override
  String get loading => 'Загрузка…';

  @override
  String get manual => 'Вручную';

  @override
  String get modifySection => 'Изменить раздел';

  @override
  String get mustNotBeEmpty => 'Поле не может быть пустым';

  @override
  String get name => 'Название';

  @override
  String get newSection => 'Новый раздел';

  @override
  String get noDateFormatSpecified => 'Формат даты не задан';

  @override
  String get noTimeFormatSpecified => 'Формат времени не задан';

  @override
  String get allApplications => 'Все приложения';

  @override
  String get nonTvApplications => 'Приложения для телефонов и планшетов';

  @override
  String get open => 'Открыть';

  @override
  String get orSelectFormatSpecifiers => 'Или выберите обозначения формата';

  @override
  String get picture => 'Изображение';

  @override
  String removeFrom(String name) {
    return 'Убрать из «$name»';
  }

  @override
  String get renameCategory => 'Переименовать категорию';

  @override
  String get reorder => 'Изменить порядок';

  @override
  String get row => 'Ряд';

  @override
  String get rowHeight => 'Высота ряда';

  @override
  String get save => 'Сохранить';

  @override
  String get spacer => 'Разделитель';

  @override
  String get spacerMaxHeightRequirement =>
      'Высота разделителя превышает допустимую';

  @override
  String get statusBar => 'Строка состояния';

  @override
  String get settings => 'Настройки';

  @override
  String get show => 'Показать';

  @override
  String get showCategoryTitles => 'Показывать заголовки категорий';

  @override
  String get sort => 'Сортировка';

  @override
  String get systemSettings => 'Системные настройки';

  @override
  String get updateCheck => 'Проверить обновления';

  @override
  String get updateNoUpdateTitle => 'Обновлений нет';

  @override
  String updateNoUpdateBody(String currentVersion) {
    return 'Установлена последняя версия ($currentVersion).';
  }

  @override
  String get updateAvailableTitle => 'Доступно обновление';

  @override
  String updateAvailableBody(String latestVersion, String currentVersion) {
    return 'Доступна версия $latestVersion. Установлена версия $currentVersion.';
  }

  @override
  String get updateChangelog => 'Список изменений';

  @override
  String get updateDownloadButton => 'Скачать';

  @override
  String get updateReadyToInstallTitle => 'Обновление готово к установке';

  @override
  String updateReadyToInstallBody(String latestVersion) {
    return 'APK версии $latestVersion скачан. Начать установку?';
  }

  @override
  String get updateInstallButton => 'Установить';

  @override
  String get updateInstallPermissionTitle => 'Разрешите установку APK';

  @override
  String get updateInstallPermissionBody =>
      'Чтобы установить обновление, разрешите Arc Launcher установку приложений из этого источника.';

  @override
  String get updateOpenPermissionSettingsButton =>
      'Открыть настройки разрешений';

  @override
  String get updateErrorGeneric => 'Не удалось выполнить обновление.';

  @override
  String textAboutDialog(String repoUrl) {
    return 'Arc Launcher — лаунчер с открытым кодом для Android TV на основе FLauncher.\n\nРазработчик — Меддури Бадис.\nИсходный код: $repoUrl.';
  }

  @override
  String get textEmptyCategory => 'В этой категории нет приложений';

  @override
  String get time => 'Время';

  @override
  String get titleStatusBarSettingsPage => 'Настройки строки состояния';

  @override
  String get tvApplications => 'Приложения для ТВ';

  @override
  String get type => 'Тип';

  @override
  String get typeInTheDateFormat => 'Введите формат даты';

  @override
  String get typeInTheHourFormat => 'Введите формат времени';

  @override
  String get uninstall => 'Удалить приложение';

  @override
  String get wallpaper => 'Обои';

  @override
  String get withEllipsisAddTo => 'Добавить в…';

  @override
  String get dayStartsAt => 'Day starts at';

  @override
  String get nightStartsAt => 'Night starts at';

  @override
  String get timeBasedWallpaper => 'Обои по времени суток';

  @override
  String get openverseInterval => 'Interval';

  @override
  String get openverseSlideshow => 'Openverse slideshow';

  @override
  String get openverseEnable => 'Enable';

  @override
  String get openverseQuery => 'Search query';

  @override
  String get openverseQueryHelp =>
      'Search terms for Openverse images, e.g. \'mountain lake\'';

  @override
  String get unsplashSlideshow => 'Слайд-шоу обоев';

  @override
  String get unsplashEnable => 'Показывать фото Unsplash';

  @override
  String get unsplashAccessKey => 'Ключ доступа Unsplash';

  @override
  String get unsplashAccessKeyHelp =>
      'Введите ключ доступа из настроек приложения Unsplash Developers.';

  @override
  String get unsplashNotSet => 'Не задан';

  @override
  String get unsplashInterval => 'Интервал смены обоев';

  @override
  String unsplashIntervalMinutes(int minutes) {
    return '$minutes мин';
  }

  @override
  String get slideshowCategories => 'Темы слайд-шоу';

  @override
  String get slideshowDay => 'День';

  @override
  String get slideshowNight => 'Ночь';

  @override
  String unsplashPhotoCredit(String author) {
    return 'Фото: $author / Unsplash';
  }

  @override
  String get pickDayWallpaper => 'Выбрать дневные обои';

  @override
  String get pickNightWallpaper => 'Выбрать ночные обои';

  @override
  String get video => 'Видео';

  @override
  String get pickDayVideoWallpaper => 'Выбрать дневные видеообои';

  @override
  String get pickNightVideoWallpaper => 'Выбрать ночные видеообои';

  @override
  String get watchNextSectionTitle => 'Продолжить просмотр';

  @override
  String get showWatchNextSection => 'Показывать ряд «Продолжить просмотр»';

  @override
  String get watchNextPermissionTitle => 'Доступ к телепрограммам';

  @override
  String get watchNextPermissionBody =>
      'Разрешите Arc читать список телепрограмм для показа карточек на главном экране.';

  @override
  String get watchNextGrantPermission => 'Разрешить доступ';

  @override
  String get watchNextCheckPermission => 'Проверить доступ';

  @override
  String get interface => 'Интерфейс';

  @override
  String get system => 'Система';

  @override
  String get accentColor => 'Цвет акцента';

  @override
  String get miscellaneous => 'Прочее';

  @override
  String get brightnessScheduler => 'Расписание яркости';

  @override
  String get screensaverSettings => 'Настройки заставки';

  @override
  String get screensaverClockStyle => 'Стиль часов заставки';

  @override
  String get wifiUsagePeriod => 'Период статистики трафика';

  @override
  String get showAppNamesBelowIcons => 'Показывать названия под плитками';

  @override
  String get wifiUsage => 'Расход трафика Wi-Fi';

  @override
  String get dailyWifiUsageGrantAccess => 'Доступ к статистике';

  @override
  String get dailyWifiUsageGrantAccessSemantics =>
      'Разрешить доступ к статистике';

  @override
  String get dailyWifiUsageLabelDaily => 'За день: ';

  @override
  String get dailyWifiUsageLabelWeekly => 'За неделю: ';

  @override
  String get dailyWifiUsageLabelMonthly => 'За месяц: ';

  @override
  String get networkIndicator => 'Индикатор сети';

  @override
  String get customName => 'Своё название';

  @override
  String get lastUsed => 'По недавнему запуску';

  @override
  String get daily => 'За день';

  @override
  String get weekly => 'За неделю';

  @override
  String get monthly => 'За месяц';

  @override
  String get grantPermission => 'Разрешить';

  @override
  String get checkStatus => 'Проверить состояние';

  @override
  String get watchNextBigPictureMode => 'Крупный план';

  @override
  String get watchNextBigPictureModeDescription =>
      'Показывать выбранную обложку на весь экран';

  @override
  String get watchNextWatch => 'Смотреть';

  @override
  String get watchNextResume => 'Продолжить';

  @override
  String get watchNextRefresh => 'Обновить контент';

  @override
  String get watchNextRefreshDescription =>
      'Заново загрузить карточки и обложки';

  @override
  String get watchNextRefreshed => 'Контент обновлён';

  @override
  String get watchNextFilterApps => 'Фильтр приложений';

  @override
  String get watchNextFilterAppsDescription =>
      'Выбрать приложения, карточки которых будут видны в ряду';

  @override
  String get watchNextNoApps => 'Нет доступных приложений';

  @override
  String get watchNextShowAllApps => 'Показывать все приложения';

  @override
  String get watchNextHideWithoutImages => 'Скрывать карточки без обложек';

  @override
  String get watchNextHideWithoutImagesDescription =>
      'Показывать в ряду только карточки с изображениями';

  @override
  String get watchNextMaxItems => 'Максимум карточек';

  @override
  String get watchNextMaxItemsDescription => 'Ограничить число карточек в ряду';

  @override
  String get watchNextMaxItemsUnlimited => 'Без ограничения';

  @override
  String get redditWallpaper => 'Обои Reddit';

  @override
  String get redditWallpaperEnable => 'Показывать фото Reddit';

  @override
  String get redditSubreddits => 'Сообщества Reddit';

  @override
  String get redditSort => 'Сортировка Reddit';

  @override
  String get redditSortHot => 'Популярное';

  @override
  String get redditSortTopDay => 'Лучшее за день';

  @override
  String get redditSortTopWeek => 'Лучшее за неделю';

  @override
  String get redditSortTopMonth => 'Лучшее за месяц';

  @override
  String get redditSortTopAll => 'Лучшее за всё время';

  @override
  String get redditSortNew => 'Новое';

  @override
  String get redditInterval => 'Интервал смены обоев';

  @override
  String redditIntervalMinutes(int minutes) {
    return '$minutes мин';
  }

  @override
  String get redditInterval1Hour => '1 ч';

  @override
  String redditIntervalHours(int hours) {
    return '$hours ч';
  }

  @override
  String get redditInterval1Day => '1 день';

  @override
  String redditIntervalDays(int days) {
    return '$days дн.';
  }

  @override
  String get redditClientId => 'Идентификатор приложения Reddit';

  @override
  String get redditClientIdHelp =>
      'Введите идентификатор приложения из настроек Reddit.';

  @override
  String get redditChangeNow => 'Сменить обои сейчас';

  @override
  String get redditAddSubreddit => 'Добавить сообщество';

  @override
  String get redditSubredditName => 'Название сообщества';

  @override
  String get redditSubredditAdded => 'Сообщество добавлено';

  @override
  String get redditSubredditInvalid => 'Недопустимое название сообщества';

  @override
  String get redditWallpaperUpdated => 'Обои обновлены';

  @override
  String get redditWallpaperFailed => 'Не удалось обновить обои';

  @override
  String get addToFavorites => 'Добавить в избранное';

  @override
  String get removeFromFavorites => 'Убрать из избранного';

  @override
  String get addToCategory => 'Добавить в категорию';

  @override
  String get setCustomBanner => 'Установить свой баннер';

  @override
  String get clearCustomBanner => 'Убрать свой баннер';

  @override
  String customBannerSetFailed(String error) {
    return 'Не удалось установить баннер: $error';
  }

  @override
  String customBannerClearFailed(String error) {
    return 'Не удалось убрать баннер: $error';
  }

  @override
  String get selectImage => 'Выбрать изображение';

  @override
  String get selectVideo => 'Выбрать видео';

  @override
  String mediaItemCount(int count) {
    return 'Файлов: $count';
  }

  @override
  String get noImagesFound => 'Изображения не найдены';

  @override
  String get noVideosFound => 'Видео не найдены';

  @override
  String get mediaNavigationHint => 'Используйте стрелки для навигации';

  @override
  String get mediaSelectionHint => 'Нажмите OK для выбора';

  @override
  String get mediaPermissionRequired => 'Требуется доступ к медиафайлам';

  @override
  String get mediaPermissionHelp =>
      'Разрешите Arc доступ к изображениям и видео в настройках Android.';

  @override
  String get preview => 'Предпросмотр';

  @override
  String get colorPurple => 'Фиолетовый';

  @override
  String get colorTeal => 'Бирюзовый';

  @override
  String get colorBlue => 'Синий';

  @override
  String get colorOrange => 'Оранжевый';

  @override
  String get colorPink => 'Розовый';

  @override
  String get colorGreen => 'Зелёный';

  @override
  String get colorWhite => 'Белый';

  @override
  String get colorYellow => 'Жёлтый';

  @override
  String get colorRed => 'Красный';

  @override
  String get colorCyan => 'Голубой';

  @override
  String get colorIndigo => 'Индиго';

  @override
  String get colorLime => 'Лаймовый';

  @override
  String get colorAmber => 'Янтарный';

  @override
  String get colorRose => 'Розово-красный';

  @override
  String get colorIceBlue => 'Ледяной голубой';

  @override
  String get clockStyleMinimal => 'Минималистичные';

  @override
  String get clockStyleMinimalDescription => 'Простые тонкие цифры';

  @override
  String get clockStyleBold => 'Жирные';

  @override
  String get clockStyleBoldDescription => 'Крупные жирные цифры';

  @override
  String get clockStyleRetro => 'Ретро';

  @override
  String get clockStyleRetroDescription => 'Часы в ретростиле';

  @override
  String get clockStyleElegant => 'Элегантные';

  @override
  String get clockStyleElegantDescription => 'Часы с классической типографикой';

  @override
  String get clockStyleNeon => 'Неоновые';

  @override
  String get clockStyleNeonDescription => 'Цифры с неоновым свечением';

  @override
  String get clockStylePixel => 'Пиксельные';

  @override
  String get clockStylePixelDescription => 'Цифры в пиксельном стиле';

  @override
  String get clockStyleDigital => 'Цифровые';

  @override
  String get clockStyleDigitalDescription => 'Цифры в стиле электронных часов';

  @override
  String get brightnessPermissionRequired =>
      'Требуется разрешение на изменение яркости';

  @override
  String get brightnessPermissionHelp =>
      'Разрешите Arc изменять системные настройки яркости.';

  @override
  String get brightnessExperimentalNotice => 'Экспериментальная функция';

  @override
  String get brightnessDeviceSupportNote => 'Поддержка зависит от устройства.';

  @override
  String get enableBrightnessScheduler => 'Включить расписание яркости';

  @override
  String currentBrightnessSlot(String slot) {
    return 'Сейчас: $slot';
  }

  @override
  String get brightnessSlotMorning => 'Утро';

  @override
  String get brightnessSlotDay => 'День';

  @override
  String get brightnessSlotAfternoon => 'После полудня';

  @override
  String get brightnessSlotEvening => 'Вечер';

  @override
  String get brightnessSlotNight => 'Ночь';

  @override
  String get wallpaperBuiltInGallery => 'Встроенный каталог';

  @override
  String get wallpaperCustomFolder => 'Своя папка';

  @override
  String get wallpaperFolderPath => 'Путь к папке';

  @override
  String get wallpaperFolderUnreadable =>
      'Не удалось открыть папку. Проверьте путь и разрешения.';
}
