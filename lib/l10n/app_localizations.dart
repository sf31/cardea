import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_it.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('it'),
  ];

  /// Label for cancel button
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancelBtnLabel;

  /// Label for delete button
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get deleteBtnLabel;

  /// Label for edit button
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get editBtnLabel;

  /// Label for save button
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get saveBtnLabel;

  /// Label for add button
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get addBtnLabel;

  /// Label for copy to clipboard button
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get copyToClipboardBtnLabel;

  /// Label for copied to clipboard confirmation
  ///
  /// In en, this message translates to:
  /// **'Copied to clipboard'**
  String get copiedToClipboardLabel;

  /// Label for retry buttons
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retryBtnLabel;

  /// Message displayed while local data is loading
  ///
  /// In en, this message translates to:
  /// **'Loading data...'**
  String get dataLoadingLabel;

  /// Error displayed when local data cannot be loaded
  ///
  /// In en, this message translates to:
  /// **'Unable to load your data. Please try again.'**
  String get dataLoadError;

  /// Error displayed when a local data change cannot be saved
  ///
  /// In en, this message translates to:
  /// **'Unable to save changes. Please try again.'**
  String get persistenceSaveError;

  /// Label for loyalty cards
  ///
  /// In en, this message translates to:
  /// **'Loyalty Cards'**
  String get loyaltyCardsLabel;

  /// Label for shopping list
  ///
  /// In en, this message translates to:
  /// **'Shopping List'**
  String get shoppingListLabel;

  /// Label for the loyalty cards tab in the bottom navigation
  ///
  /// In en, this message translates to:
  /// **'Cards'**
  String get bottomNavLoyaltyCards;

  /// Label for the shopping list tab in the bottom navigation
  ///
  /// In en, this message translates to:
  /// **'Shopping'**
  String get bottomNavShoppingList;

  /// Title for the welcome message
  ///
  /// In en, this message translates to:
  /// **'Welcome to Cardea!'**
  String get welcomeMsgTitle;

  /// Body text for the welcome message
  ///
  /// In en, this message translates to:
  /// **'This app is still under development, so please be aware of potential bugs and missing features.'**
  String get welcomeMsgBody;

  /// Hint text for the welcome message
  ///
  /// In en, this message translates to:
  /// **'Hint: you can import/export your data in the settings page for backup or transfer to another device.'**
  String get welcomeMsgHint;

  /// Button text to dismiss the welcome message
  ///
  /// In en, this message translates to:
  /// **'Got it!'**
  String get welcomeMsgButton;

  /// Title for the loyalty cards section
  ///
  /// In en, this message translates to:
  /// **'Your Cards'**
  String get loyaltyCardSectionTitle;

  /// Button text to add a new loyalty card
  ///
  /// In en, this message translates to:
  /// **'New Card'**
  String get loyaltyCardNewBtn;

  /// Text displayed when there are no loyalty cards
  ///
  /// In en, this message translates to:
  /// **'Mmmh... nothing here yet!'**
  String get loyaltyCardEmptyLabel;

  /// Instruction text to add the first loyalty card
  ///
  /// In en, this message translates to:
  /// **'Tap the + button below to add your first Card.'**
  String get loyaltyCardEmptyBtn;

  /// Label for sorting options
  ///
  /// In en, this message translates to:
  /// **'Sort by'**
  String get loyaltyCardSortBy;

  /// Label for sort by name option
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get loyaltyCardSortByName;

  /// Label for sort by usage option
  ///
  /// In en, this message translates to:
  /// **'Most used'**
  String get loyaltyCardSortByUsage;

  /// Label of the button that opens the loyalty card search
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get loyaltyCardSearchBtn;

  /// Label for the search bar to find a loyalty card
  ///
  /// In en, this message translates to:
  /// **'Find a Card'**
  String get loyaltyCardSearchLabel;

  /// Text displayed when no search results are found
  ///
  /// In en, this message translates to:
  /// **'No results found for {searchTerm}.'**
  String loyaltyCardEmptySearchResult(String searchTerm);

  /// Label for the scan card button in the loyalty card manager
  ///
  /// In en, this message translates to:
  /// **'Point the camera at the barcode on your card'**
  String get loyaltyCardManagerScanLabel;

  /// Label for the manual code entry option in the loyalty card manager
  ///
  /// In en, this message translates to:
  /// **'Type the card number'**
  String get loyaltyCardManagerScanManually;

  /// Prompt above the button that opens manual card number entry from the scanner
  ///
  /// In en, this message translates to:
  /// **'No barcode, or it won\'t scan?'**
  String get loyaltyCardManagerScanManuallyHint;

  /// Tooltip for the scanner flashlight toggle
  ///
  /// In en, this message translates to:
  /// **'Flashlight'**
  String get loyaltyCardManagerFlashlight;

  /// Title for the loyalty card manager when adding a new card
  ///
  /// In en, this message translates to:
  /// **'Add New Card'**
  String get loyaltyCardManagerTitleNew;

  /// Title for the loyalty card manager when editing an existing card
  ///
  /// In en, this message translates to:
  /// **'Edit Card'**
  String get loyaltyCardManagerTitleEdit;

  /// Label for the color picker in the loyalty card manager
  ///
  /// In en, this message translates to:
  /// **'Pick a color'**
  String get loyaltyCardManagerColorLabel;

  /// Label for the card name input field in the loyalty card manager
  ///
  /// In en, this message translates to:
  /// **'Card Name'**
  String get loyaltyCardManagerNameLabel;

  /// Label for the card number input field in the loyalty card manager
  ///
  /// In en, this message translates to:
  /// **'Card number'**
  String get loyaltyCardManagerBarcodeLabel;

  /// Error message when the card number is missing
  ///
  /// In en, this message translates to:
  /// **'Please enter the card number.'**
  String get loyaltyCardManagerMissingBarcode;

  /// Error message when the card number cannot be encoded with the selected barcode type
  ///
  /// In en, this message translates to:
  /// **'This number is not valid for {format}.'**
  String loyaltyCardManagerInvalidBarcode(String format);

  /// Label for the barcode type field in the loyalty card manager
  ///
  /// In en, this message translates to:
  /// **'Barcode type'**
  String get loyaltyCardManagerFormatLabel;

  /// Error message when the card name is missing
  ///
  /// In en, this message translates to:
  /// **'Please provide a name for the card.'**
  String get loyaltyCardManagerMissingName;

  /// Title for the loyalty card deletion confirmation
  ///
  /// In en, this message translates to:
  /// **'Delete this card?'**
  String get loyaltyCardDeleteConfirmTitle;

  /// Body text for the loyalty card deletion confirmation
  ///
  /// In en, this message translates to:
  /// **'This card will be permanently deleted.'**
  String get loyaltyCardDeleteConfirmBody;

  /// Title for the settings section
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsSectionTitle;

  /// Button text for the import/export data option in settings
  ///
  /// In en, this message translates to:
  /// **'Import/Export Data'**
  String get settingsImportExportBtn;

  /// Button text for the theme option in settings
  ///
  /// In en, this message translates to:
  /// **'Dark Theme'**
  String get settingsDarkTheme;

  /// Label for the export option in import/export settings
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get settingsExportLabel;

  /// Button text to export data
  ///
  /// In en, this message translates to:
  /// **'Export Data'**
  String get settingsExportBtn;

  /// Text displayed while export is in progress
  ///
  /// In en, this message translates to:
  /// **'Exporting...'**
  String get settingsExportInProgress;

  /// Message displayed when data export is successful
  ///
  /// In en, this message translates to:
  /// **'Data exported successfully!'**
  String get settingsExportSuccess;

  /// Error message displayed when data export fails
  ///
  /// In en, this message translates to:
  /// **'Failed to export data. Please try again.'**
  String get settingsExportError;

  /// Label for the import option in import/export settings
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get settingsImportLabel;

  /// Button text to import data
  ///
  /// In en, this message translates to:
  /// **'Select file'**
  String get settingsImportBtn;

  /// Text displayed while import is in progress
  ///
  /// In en, this message translates to:
  /// **'Importing...'**
  String get settingsImportInProgress;

  /// Message displayed when data import is successful
  ///
  /// In en, this message translates to:
  /// **'Data imported successfully!'**
  String get settingsImportSuccess;

  /// Error message displayed when data import fails
  ///
  /// In en, this message translates to:
  /// **'Failed to import data. Please ensure the file is valid.'**
  String get settingsImportError;

  /// Title for the import confirmation dialog
  ///
  /// In en, this message translates to:
  /// **'Replace existing data?'**
  String get settingsImportConfirmTitle;

  /// Body text for the import confirmation dialog
  ///
  /// In en, this message translates to:
  /// **'Replace the selected collections on this device. Selecting a collection with 0 entries clears it.'**
  String get settingsImportConfirmBody;

  /// Confirm action text for the import confirmation dialog
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get settingsImportConfirmAction;

  /// Title for the shopping list section
  ///
  /// In en, this message translates to:
  /// **'Shopping List'**
  String get shoppingListSectionTitle;

  /// Button text to add a new item to the shopping list
  ///
  /// In en, this message translates to:
  /// **'New Item'**
  String get shoppingListNewItemBtn;

  /// Text displayed when the shopping list is empty
  ///
  /// In en, this message translates to:
  /// **'Your shopping list is empty!'**
  String get shoppingListEmptyLabel;

  /// Hint text for the shopping list input field
  ///
  /// In en, this message translates to:
  /// **'What do you need to buy?'**
  String get shoppingListInputHint;

  /// Title for the completed shopping items section
  ///
  /// In en, this message translates to:
  /// **'Completed ({count})'**
  String shoppingListCompletedSectionTitle(int count);

  /// Button to permanently delete completed shopping items
  ///
  /// In en, this message translates to:
  /// **'Clear completed'**
  String get shoppingListClearCompletedBtn;

  /// Title for the completed shopping items confirmation dialog
  ///
  /// In en, this message translates to:
  /// **'Clear completed items?'**
  String get shoppingListClearCompletedTitle;

  /// Body for the completed shopping items confirmation dialog
  ///
  /// In en, this message translates to:
  /// **'Completed items will be permanently deleted.'**
  String get shoppingListClearCompletedBody;

  /// No description provided for @shoppingListAllDoneLabel.
  ///
  /// In en, this message translates to:
  /// **'Everything is checked off.'**
  String get shoppingListAllDoneLabel;

  /// No description provided for @shoppingListNoCompletedLabel.
  ///
  /// In en, this message translates to:
  /// **'No completed items.'**
  String get shoppingListNoCompletedLabel;

  /// Title of the sync screen and its settings entry
  ///
  /// In en, this message translates to:
  /// **'Sync'**
  String get syncTitle;

  /// No description provided for @syncHeadline.
  ///
  /// In en, this message translates to:
  /// **'Sync your cards and shopping list'**
  String get syncHeadline;

  /// No description provided for @syncSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Share loyalty cards and the shopping list with everyone in your household, on all their devices.'**
  String get syncSubtitle;

  /// No description provided for @syncLearnMore.
  ///
  /// In en, this message translates to:
  /// **'Learn more'**
  String get syncLearnMore;

  /// No description provided for @syncShowPassword.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get syncShowPassword;

  /// No description provided for @syncHidePassword.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get syncHidePassword;

  /// No description provided for @syncLearnMoreTitle.
  ///
  /// In en, this message translates to:
  /// **'How sync works'**
  String get syncLearnMoreTitle;

  /// No description provided for @syncStartBtn.
  ///
  /// In en, this message translates to:
  /// **'Turn on sync'**
  String get syncStartBtn;

  /// No description provided for @syncOwnServerBtn.
  ///
  /// In en, this message translates to:
  /// **'Use my own server'**
  String get syncOwnServerBtn;

  /// No description provided for @syncStartQuestion.
  ///
  /// In en, this message translates to:
  /// **'How do you want to start?'**
  String get syncStartQuestion;

  /// Shows the self-hosted server the user chose
  ///
  /// In en, this message translates to:
  /// **'Server: {server}'**
  String syncUsingServer(String server);

  /// No description provided for @syncNotAvailableNow.
  ///
  /// In en, this message translates to:
  /// **'Sync isn\'t available right now. Check your connection and try again.'**
  String get syncNotAvailableNow;

  /// No description provided for @syncUpdateAppNeeded.
  ///
  /// In en, this message translates to:
  /// **'Update Cardea to use sync.'**
  String get syncUpdateAppNeeded;

  /// No description provided for @syncCreateHouseholdTitle.
  ///
  /// In en, this message translates to:
  /// **'Create a household'**
  String get syncCreateHouseholdTitle;

  /// No description provided for @syncCreateHouseholdBody.
  ///
  /// In en, this message translates to:
  /// **'Start here if this is your household\'s first device.'**
  String get syncCreateHouseholdBody;

  /// No description provided for @syncCreateHouseholdClosed.
  ///
  /// In en, this message translates to:
  /// **'New households can\'t be created right now.'**
  String get syncCreateHouseholdClosed;

  /// No description provided for @syncJoinOptionBody.
  ///
  /// In en, this message translates to:
  /// **'Another device already syncs? Scan the code it shows.'**
  String get syncJoinOptionBody;

  /// No description provided for @syncSignInOptionBody.
  ///
  /// In en, this message translates to:
  /// **'You already have a household account.'**
  String get syncSignInOptionBody;

  /// No description provided for @syncOwnServerTitle.
  ///
  /// In en, this message translates to:
  /// **'Your own server'**
  String get syncOwnServerTitle;

  /// No description provided for @syncOwnServerBody.
  ///
  /// In en, this message translates to:
  /// **'Connect to a Cardea sync server that you, or someone you trust, runs.'**
  String get syncOwnServerBody;

  /// No description provided for @syncConnectBtn.
  ///
  /// In en, this message translates to:
  /// **'Connect'**
  String get syncConnectBtn;

  /// No description provided for @syncContinueWithServer.
  ///
  /// In en, this message translates to:
  /// **'Continue with this server'**
  String get syncContinueWithServer;

  /// No description provided for @syncVersionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get syncVersionsTitle;

  /// No description provided for @syncProtocolLabel.
  ///
  /// In en, this message translates to:
  /// **'Sync protocol'**
  String get syncProtocolLabel;

  /// Server sync protocol version next to the one this app speaks
  ///
  /// In en, this message translates to:
  /// **'{server} (app: {app})'**
  String syncProtocolValue(int server, int app);

  /// No description provided for @syncFeaturesTitle.
  ///
  /// In en, this message translates to:
  /// **'Features'**
  String get syncFeaturesTitle;

  /// No description provided for @syncLimitsTitle.
  ///
  /// In en, this message translates to:
  /// **'Limits'**
  String get syncLimitsTitle;

  /// No description provided for @syncServerMaxEditsLabel.
  ///
  /// In en, this message translates to:
  /// **'Changes per request'**
  String get syncServerMaxEditsLabel;

  /// No description provided for @syncServerMaxRequestLabel.
  ///
  /// In en, this message translates to:
  /// **'Request size'**
  String get syncServerMaxRequestLabel;

  /// No description provided for @syncPasteInvitation.
  ///
  /// In en, this message translates to:
  /// **'Paste invitation link'**
  String get syncPasteInvitation;

  /// Explains what sync does
  ///
  /// In en, this message translates to:
  /// **'Everyone in your household can see and edit all cards and shopping items, including completed ones. Offline changes sync when you reopen the app or reconnect.'**
  String get syncIntroBody;

  /// Explains what stays local
  ///
  /// In en, this message translates to:
  /// **'Preferences and how often you use each card stay on this device.'**
  String get syncIntroLocal;

  /// Explains that the server operator can read synced data
  ///
  /// In en, this message translates to:
  /// **'Whoever runs the sync service can read your cards and shopping list.'**
  String get syncIntroOperator;

  /// Label of the sync server address field
  ///
  /// In en, this message translates to:
  /// **'Server address'**
  String get syncServerAddressLabel;

  /// Hint of the sync server address field
  ///
  /// In en, this message translates to:
  /// **'sync.example.com'**
  String get syncServerAddressHint;

  /// Error for an invalid sync server address
  ///
  /// In en, this message translates to:
  /// **'Enter a valid HTTPS address, such as sync.example.com.'**
  String get syncServerAddressInvalid;

  /// Error when the sync server cannot be reached
  ///
  /// In en, this message translates to:
  /// **'Can\'t reach the server. Check the address and your connection.'**
  String get syncServerUnreachable;

  /// Error when the address does not answer like a sync server
  ///
  /// In en, this message translates to:
  /// **'This address doesn\'t look like a Cardea sync server.'**
  String get syncNotACardeaServer;

  /// Error when the sync server reports an outage
  ///
  /// In en, this message translates to:
  /// **'The server is temporarily unavailable. Try again later.'**
  String get syncServerUnavailable;

  /// Error when the sync server rate limits the app
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Try again later.'**
  String get syncRateLimited;

  /// Error when the sync server rate limits the app, with the wait time
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Try again in {seconds} seconds.'**
  String syncRateLimitedSeconds(int seconds);

  /// Error when the sync server protocol is not supported
  ///
  /// In en, this message translates to:
  /// **'This server uses a different sync version. Update Cardea or choose another server.'**
  String get syncServerIncompatible;

  /// Shown when the sync server is supported
  ///
  /// In en, this message translates to:
  /// **'Compatible server'**
  String get syncServerCompatible;

  /// Label for the sync server version
  ///
  /// In en, this message translates to:
  /// **'Server version'**
  String get syncServerVersionLabel;

  /// Label for whether the server accepts new accounts
  ///
  /// In en, this message translates to:
  /// **'New accounts'**
  String get syncServerRegistrationLabel;

  /// Label for whether the server verifies email addresses
  ///
  /// In en, this message translates to:
  /// **'Email verification'**
  String get syncServerEmailVerificationLabel;

  /// Label for whether the server offers password reset
  ///
  /// In en, this message translates to:
  /// **'Password reset'**
  String get syncServerPasswordResetLabel;

  /// Label for the device limit
  ///
  /// In en, this message translates to:
  /// **'Devices per household'**
  String get syncServerMaxDevicesLabel;

  /// Label for the combined card and item limit
  ///
  /// In en, this message translates to:
  /// **'Cards and items per household'**
  String get syncServerMaxEntitiesLabel;

  /// Value: new accounts accepted
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get syncOpen;

  /// Value: new accounts not accepted
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get syncClosed;

  /// Value: feature enabled
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get syncOn;

  /// Value: feature disabled
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get syncOff;

  /// Value: feature available
  ///
  /// In en, this message translates to:
  /// **'Available'**
  String get syncAvailable;

  /// Value: feature not available
  ///
  /// In en, this message translates to:
  /// **'Not available'**
  String get syncUnavailable;

  /// Error for wrong sign-in credentials
  ///
  /// In en, this message translates to:
  /// **'Email or password is incorrect.'**
  String get syncInvalidCredentials;

  /// Error for a wrong or expired email code
  ///
  /// In en, this message translates to:
  /// **'This code is wrong or has expired. Check it or ask for a new one.'**
  String get syncInvalidCode;

  /// Error when the email is already registered
  ///
  /// In en, this message translates to:
  /// **'This email already has an account. Sign in instead.'**
  String get syncEmailTaken;

  /// Error when the household has too many devices
  ///
  /// In en, this message translates to:
  /// **'This household has reached its device limit. Disconnect a device from another phone, then try again.'**
  String get syncDeviceLimitReached;

  /// Error when a server feature is disabled
  ///
  /// In en, this message translates to:
  /// **'This server doesn\'t offer this option.'**
  String get syncFeatureDisabled;

  /// Error when the account was deleted
  ///
  /// In en, this message translates to:
  /// **'This household account has been deleted.'**
  String get syncAccountDeleted;

  /// Error when the server rejects the request
  ///
  /// In en, this message translates to:
  /// **'The server didn\'t accept these details. Check them and try again.'**
  String get syncInvalidRequest;

  /// Suggested device name on Android
  ///
  /// In en, this message translates to:
  /// **'Android phone'**
  String get syncDeviceNameAndroid;

  /// Suggested device name on iOS
  ///
  /// In en, this message translates to:
  /// **'iPhone'**
  String get syncDeviceNameIos;

  /// Error for an invalid email
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address.'**
  String get syncEmailInvalid;

  /// Error for a password of the wrong length
  ///
  /// In en, this message translates to:
  /// **'Use 8 to 128 characters.'**
  String get syncPasswordLength;

  /// Error for an empty or too long device name
  ///
  /// In en, this message translates to:
  /// **'Enter a name of up to 80 characters.'**
  String get syncDeviceNameLength;

  /// Label of the account email
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get syncEmailLabel;

  /// Label of the password field
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get syncPasswordLabel;

  /// Label of the password confirmation field
  ///
  /// In en, this message translates to:
  /// **'Repeat password'**
  String get syncPasswordAgainLabel;

  /// Error when the two passwords differ
  ///
  /// In en, this message translates to:
  /// **'The passwords don\'t match.'**
  String get syncPasswordMismatch;

  /// Explains that the household shares one password
  ///
  /// In en, this message translates to:
  /// **'Everyone in your household uses this email and password to connect their devices.'**
  String get syncSharedPasswordHint;

  /// Label of the device name
  ///
  /// In en, this message translates to:
  /// **'Device name'**
  String get syncDeviceNameLabel;

  /// Help text of the device name field
  ///
  /// In en, this message translates to:
  /// **'Shown to your household in the device list.'**
  String get syncDeviceNameHelp;

  /// Title of the sign-in screen
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get syncSignInTitle;

  /// Intro of the sign-in screen
  ///
  /// In en, this message translates to:
  /// **'Sign in to your household account on {server}.'**
  String syncSignInBody(String server);

  /// Sign-in button
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get syncSignInBtn;

  /// Title of the registration screen
  ///
  /// In en, this message translates to:
  /// **'Create household account'**
  String get syncRegisterTitle;

  /// Intro of the registration screen
  ///
  /// In en, this message translates to:
  /// **'Create one account for your household on {server}.'**
  String syncRegisterBody(String server);

  /// Button that creates the account
  ///
  /// In en, this message translates to:
  /// **'Create household account'**
  String get syncCreateAccountBtn;

  /// Button that emails a verification code
  ///
  /// In en, this message translates to:
  /// **'Send code'**
  String get syncSendCodeBtn;

  /// Shown after a verification code is sent
  ///
  /// In en, this message translates to:
  /// **'We sent a code to {email}. Enter it below. If this address already has an account, the email explains how to sign in instead.'**
  String syncCodeSentBody(String email);

  /// Label of the verification code field
  ///
  /// In en, this message translates to:
  /// **'Code from the email'**
  String get syncCodeLabel;

  /// Error for a malformed code
  ///
  /// In en, this message translates to:
  /// **'Enter the 8-character code from the email.'**
  String get syncCodeInvalid;

  /// Button that sends a new verification code
  ///
  /// In en, this message translates to:
  /// **'Send a new code'**
  String get syncResendCodeBtn;

  /// Confirmation that a new code was sent
  ///
  /// In en, this message translates to:
  /// **'New code sent.'**
  String get syncCodeResent;

  /// Button to go back and change the email
  ///
  /// In en, this message translates to:
  /// **'Use a different email'**
  String get syncChangeEmailBtn;

  /// Label of the sync server address
  ///
  /// In en, this message translates to:
  /// **'Server'**
  String get syncServerLabel;

  /// Sign-out button
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get syncSignOutBtn;

  /// Title of the sign-out confirmation
  ///
  /// In en, this message translates to:
  /// **'Sign out of sync?'**
  String get syncSignOutTitle;

  /// Body of the sign-out confirmation
  ///
  /// In en, this message translates to:
  /// **'This device stops syncing. Your cards and shopping list stay on this device.'**
  String get syncSignOutBody;

  /// Error when the password confirmation is wrong
  ///
  /// In en, this message translates to:
  /// **'The password is incorrect.'**
  String get syncWrongPassword;

  /// Error when an invitation cannot be claimed
  ///
  /// In en, this message translates to:
  /// **'This invitation is invalid, already used or expired. Ask for a new one.'**
  String get syncInvitationExpired;

  /// Title of the device list
  ///
  /// In en, this message translates to:
  /// **'Devices'**
  String get syncDevicesTitle;

  /// Marks the current device in the list
  ///
  /// In en, this message translates to:
  /// **'This device'**
  String get syncThisDevice;

  /// Last activity of another device
  ///
  /// In en, this message translates to:
  /// **'Last active {date}'**
  String syncDeviceLastActive(String date);

  /// Title of the rename dialog
  ///
  /// In en, this message translates to:
  /// **'Rename this device'**
  String get syncRenameDeviceTitle;

  /// Button that disconnects a device
  ///
  /// In en, this message translates to:
  /// **'Disconnect'**
  String get syncDisconnectBtn;

  /// Title of the disconnect dialog
  ///
  /// In en, this message translates to:
  /// **'Disconnect {name}?'**
  String syncDisconnectDeviceTitle(String name);

  /// Body of the disconnect dialog
  ///
  /// In en, this message translates to:
  /// **'That device stops syncing but keeps its data. Enter the household password to confirm.'**
  String get syncDisconnectDeviceBody;

  /// Button and dialog title to disconnect every other device
  ///
  /// In en, this message translates to:
  /// **'Disconnect all other devices'**
  String get syncDisconnectOthersTitle;

  /// Body of the disconnect-all dialog
  ///
  /// In en, this message translates to:
  /// **'Every other device stops syncing but keeps its data. Open invitations stop working. Enter the household password to confirm.'**
  String get syncDisconnectOthersBody;

  /// Button and title for inviting a device
  ///
  /// In en, this message translates to:
  /// **'Add a device'**
  String get syncAddDeviceTitle;

  /// Body of the invitation password dialog
  ///
  /// In en, this message translates to:
  /// **'Enter the household password to create a single-use invitation.'**
  String get syncAddDeviceBody;

  /// Button that creates an invitation
  ///
  /// In en, this message translates to:
  /// **'Create invitation'**
  String get syncCreateInvitationBtn;

  /// Instructions on the invitation screen
  ///
  /// In en, this message translates to:
  /// **'On the other device, open Cardea, go to Settings → Sync → Turn on sync → Join a household and scan this code. You can also send the link instead.'**
  String get syncInvitationBody;

  /// Invitation expiry
  ///
  /// In en, this message translates to:
  /// **'Works once, until {time}.'**
  String syncInvitationExpires(String time);

  /// Button that copies the invitation link
  ///
  /// In en, this message translates to:
  /// **'Copy link'**
  String get syncCopyLinkBtn;

  /// Warning about sharing the invitation link
  ///
  /// In en, this message translates to:
  /// **'Anyone with this link can join your household until it is used or expires. Share it only with people you trust.'**
  String get syncInvitationLinkWarning;

  /// Title and button to join a household
  ///
  /// In en, this message translates to:
  /// **'Join a household'**
  String get syncJoinTitle;

  /// Instructions on the join screen
  ///
  /// In en, this message translates to:
  /// **'On a connected device, open Settings → Sync → Add a device to create an invitation.'**
  String get syncJoinBody;

  /// Button that scans an invitation QR code
  ///
  /// In en, this message translates to:
  /// **'Scan QR code'**
  String get syncScanInvitationBtn;

  /// Label of the invitation link field
  ///
  /// In en, this message translates to:
  /// **'Invitation link'**
  String get syncInvitationLinkLabel;

  /// Error for text that is not an invitation
  ///
  /// In en, this message translates to:
  /// **'This is not a Cardea invitation.'**
  String get syncInvitationInvalid;

  /// Continue button
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get syncContinueBtn;

  /// Asks to confirm the server before joining
  ///
  /// In en, this message translates to:
  /// **'Join the household on {server}?'**
  String syncJoinConfirmTitle(String server);

  /// Button that claims the invitation
  ///
  /// In en, this message translates to:
  /// **'Join'**
  String get syncJoinBtn;

  /// Shown when opening an invitation while signed in
  ///
  /// In en, this message translates to:
  /// **'This device is already connected to a household. Sign out in Settings > Sync before joining another.'**
  String get syncAlreadyLinked;

  /// Confirmation after joining
  ///
  /// In en, this message translates to:
  /// **'This device is now connected.'**
  String get syncJoined;

  /// Notice after the session was revoked or expired
  ///
  /// In en, this message translates to:
  /// **'This device was signed out by the server. Your data is still here. Sign in again to resume syncing.'**
  String get syncSessionRevokedNotice;

  /// Notice after the account was deleted
  ///
  /// In en, this message translates to:
  /// **'The household account was deleted. Your data is still on this device.'**
  String get syncAccountDeletedNotice;

  /// Sync status: not running
  ///
  /// In en, this message translates to:
  /// **'Sync paused'**
  String get syncStatusPaused;

  /// Sync status: connecting
  ///
  /// In en, this message translates to:
  /// **'Connecting…'**
  String get syncStatusConnecting;

  /// Sync status: up to date
  ///
  /// In en, this message translates to:
  /// **'Up to date'**
  String get syncStatusUpToDate;

  /// Sync status: offline
  ///
  /// In en, this message translates to:
  /// **'Offline. Changes are kept on this device and sync when the connection is back.'**
  String get syncStatusOffline;

  /// Sync status: first sync needs a choice
  ///
  /// In en, this message translates to:
  /// **'Review how to combine local and household data.'**
  String get syncStatusNeedsChoice;

  /// Strip above the navigation bar when offline
  ///
  /// In en, this message translates to:
  /// **'Offline: changes will sync later'**
  String get syncStripOffline;

  /// Strip when the household refused changes
  ///
  /// In en, this message translates to:
  /// **'Some changes weren\'t synced'**
  String get syncStripRefused;

  /// Strip when sync is blocked
  ///
  /// In en, this message translates to:
  /// **'Sync needs your attention'**
  String get syncStripAttention;

  /// No description provided for @syncStatusSyncing.
  ///
  /// In en, this message translates to:
  /// **'Syncing…'**
  String get syncStatusSyncing;

  /// No description provided for @syncUndoDeletionBody.
  ///
  /// In en, this message translates to:
  /// **'Cancel the deletion and restore the last household copy saved on this device.'**
  String get syncUndoDeletionBody;

  /// No description provided for @syncRestoreBody.
  ///
  /// In en, this message translates to:
  /// **'You’ll lose your unsynced changes. This device will show the last household copy saved here.'**
  String get syncRestoreBody;

  /// No description provided for @syncDismissBody.
  ///
  /// In en, this message translates to:
  /// **'This entry is already missing from both copies. Clear the unsynced deletion?'**
  String get syncDismissBody;

  /// No description provided for @syncDeleteLocalBody.
  ///
  /// In en, this message translates to:
  /// **'No household copy is available on this device. You may permanently delete the only copy.'**
  String get syncDeleteLocalBody;

  /// No description provided for @syncRefusedChanged.
  ///
  /// In en, this message translates to:
  /// **'This entry changed. Review it again.'**
  String get syncRefusedChanged;

  /// No description provided for @syncDismissBtn.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get syncDismissBtn;

  /// No description provided for @syncDeleteLocalBtn.
  ///
  /// In en, this message translates to:
  /// **'Delete local copy'**
  String get syncDeleteLocalBtn;

  /// No description provided for @syncRefusedDeletion.
  ///
  /// In en, this message translates to:
  /// **'The deletion failed. Retry to delete it for everyone, or restore it here.'**
  String get syncRefusedDeletion;

  /// No description provided for @syncRetryDeletion.
  ///
  /// In en, this message translates to:
  /// **'Retry deletion'**
  String get syncRetryDeletion;

  /// No description provided for @syncRefusedRemoved.
  ///
  /// In en, this message translates to:
  /// **'The household deleted this entry. Its changes are kept here. To share it again, add a new entry.'**
  String get syncRefusedRemoved;

  /// Title of the refused changes list
  ///
  /// In en, this message translates to:
  /// **'Changes not synced'**
  String get syncRefusedTitle;

  /// Explains refused changes
  ///
  /// In en, this message translates to:
  /// **'These changes are saved on this device only.'**
  String get syncRefusedBody;

  /// Refusal reason: storage limit
  ///
  /// In en, this message translates to:
  /// **'The household is full. Remove an unneeded card or item, then retry.'**
  String get syncRefusedLimit;

  /// Refusal reason: too large
  ///
  /// In en, this message translates to:
  /// **'This entry is too large. Shorten it and retry.'**
  String get syncRefusedTooLarge;

  /// Refusal reason: invalid data
  ///
  /// In en, this message translates to:
  /// **'The server rejected this entry. Check its details and retry.'**
  String get syncRefusedInvalid;

  /// Button that discards a refused change
  ///
  /// In en, this message translates to:
  /// **'Restore household version'**
  String get syncDiscardBtn;

  /// Name shown for a refused deletion
  ///
  /// In en, this message translates to:
  /// **'Deleted entry'**
  String get syncDeletedEntry;

  /// Import confirmation while sync is on
  ///
  /// In en, this message translates to:
  /// **'Your household data stays unchanged. Review the import in Settings → Sync before sharing it.'**
  String get settingsImportConfirmSyncedBody;

  /// No description provided for @settingsImportUnsent.
  ///
  /// In en, this message translates to:
  /// **'Unsynced changes in these collections will be lost. Cancel and export a copy first to keep them.'**
  String get settingsImportUnsent;

  /// No description provided for @settingsImportPending.
  ///
  /// In en, this message translates to:
  /// **'Imported on this device. Open Settings → Sync when online to combine your data.'**
  String get settingsImportPending;

  /// No description provided for @firstSyncReviewChanged.
  ///
  /// In en, this message translates to:
  /// **'The data changed during review. Check the latest data before continuing.'**
  String get firstSyncReviewChanged;

  /// No description provided for @firstSyncImportBody.
  ///
  /// In en, this message translates to:
  /// **'Choose how to combine your import with household data. Merging can bring back previously deleted entries. If you leave now, the import stays on this device for later review.'**
  String get firstSyncImportBody;

  /// Title of the first-sync choice screen
  ///
  /// In en, this message translates to:
  /// **'Combine your data'**
  String get firstSyncTitle;

  /// Intro of the first-sync choice screen
  ///
  /// In en, this message translates to:
  /// **'Choose what to do with the data on this device. Merging can bring back entries the household previously deleted. Nothing changes until you continue.'**
  String get firstSyncBody;

  /// Counts per side
  ///
  /// In en, this message translates to:
  /// **'On this device: {local} · In the household: {household}'**
  String firstSyncCounts(int local, int household);

  /// Merge choice
  ///
  /// In en, this message translates to:
  /// **'Merge'**
  String get firstSyncMerge;

  /// Explains merging cards
  ///
  /// In en, this message translates to:
  /// **'Add this device\'s cards that the household doesn\'t have. Identical cards are kept once.'**
  String get firstSyncMergeCards;

  /// Explains merging items
  ///
  /// In en, this message translates to:
  /// **'Add this device\'s items that the household doesn\'t have. Items with the same name are kept once, and stay on the list if either copy still needs buying.'**
  String get firstSyncMergeItems;

  /// Use household choice
  ///
  /// In en, this message translates to:
  /// **'Use household data'**
  String get firstSyncUseHousehold;

  /// Explains using household data
  ///
  /// In en, this message translates to:
  /// **'Remove this device\'s copy and use the household\'s.'**
  String get firstSyncUseHouseholdBody;

  /// Lists household cards similar to a local card
  ///
  /// In en, this message translates to:
  /// **'Looks like this household card:\n{cards}'**
  String firstSyncSimilarCards(String cards);

  /// Adds the local card as a separate card
  ///
  /// In en, this message translates to:
  /// **'Add mine too'**
  String get firstSyncAddCard;

  /// Opens the card editor before adding
  ///
  /// In en, this message translates to:
  /// **'Edit, then add'**
  String get firstSyncEditCard;

  /// Removes the local copy
  ///
  /// In en, this message translates to:
  /// **'Discard mine'**
  String get firstSyncDiscardCard;

  /// Shown while card decisions are missing
  ///
  /// In en, this message translates to:
  /// **'Choose what to do with each similar card first.'**
  String get firstSyncDecideCards;

  /// Title of the removal confirmation
  ///
  /// In en, this message translates to:
  /// **'Remove data from this device?'**
  String get firstSyncRemoveTitle;

  /// Body of the removal confirmation
  ///
  /// In en, this message translates to:
  /// **'{cards} cards and {items} items will be removed from this device. This can\'t be undone.'**
  String firstSyncRemoveBody(int cards, int items);

  /// Confirms local removal
  ///
  /// In en, this message translates to:
  /// **'Remove and continue'**
  String get firstSyncRemoveBtn;

  /// Section title on the sync page
  ///
  /// In en, this message translates to:
  /// **'Household account'**
  String get syncAccountTitle;

  /// Title of the change password screen
  ///
  /// In en, this message translates to:
  /// **'Change password'**
  String get syncChangePasswordTitle;

  /// Intro of the change password screen
  ///
  /// In en, this message translates to:
  /// **'The household shares one password. Devices that stay signed in keep syncing.'**
  String get syncChangePasswordBody;

  /// Current password field
  ///
  /// In en, this message translates to:
  /// **'Current password'**
  String get syncCurrentPasswordLabel;

  /// New password field
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get syncNewPasswordLabel;

  /// Switch on the change password screen
  ///
  /// In en, this message translates to:
  /// **'Sign out other devices'**
  String get syncDisconnectOthersOption;

  /// Explains the switch
  ///
  /// In en, this message translates to:
  /// **'They can sign in again with the new password.'**
  String get syncDisconnectOthersOptionBody;

  /// Confirms the password change
  ///
  /// In en, this message translates to:
  /// **'Change password'**
  String get syncChangePasswordBtn;

  /// Shown after the password changed
  ///
  /// In en, this message translates to:
  /// **'Password changed'**
  String get syncPasswordChanged;

  /// Title of the change email screen
  ///
  /// In en, this message translates to:
  /// **'Change email'**
  String get syncChangeEmailTitle;

  /// Intro of the change email screen
  ///
  /// In en, this message translates to:
  /// **'Enter the household\'s new email address and the password.'**
  String get syncChangeEmailBody;

  /// New email field
  ///
  /// In en, this message translates to:
  /// **'New email'**
  String get syncNewEmailLabel;

  /// Shown while confirming a new email
  ///
  /// In en, this message translates to:
  /// **'We sent a code to {email}. The current address keeps working until you confirm the new one.'**
  String syncEmailCodeSentBody(String email);

  /// Confirms the new email
  ///
  /// In en, this message translates to:
  /// **'Confirm email'**
  String get syncConfirmEmailBtn;

  /// Shown after the email changed
  ///
  /// In en, this message translates to:
  /// **'Email changed'**
  String get syncEmailChanged;

  /// Delete account action and dialog title
  ///
  /// In en, this message translates to:
  /// **'Delete household account'**
  String get syncDeleteAccountTitle;

  /// Explains account deletion
  ///
  /// In en, this message translates to:
  /// **'This deletes the household\'s synced cards and shopping list from the server and signs out every device. Each device keeps its own copy. This can\'t be undone. Enter the password to confirm.'**
  String get syncDeleteAccountBody;

  /// Confirms account deletion
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get syncDeleteAccountBtn;

  /// Opens the password reset
  ///
  /// In en, this message translates to:
  /// **'Forgot your password?'**
  String get syncForgotPasswordBtn;

  /// Title of the password reset screen
  ///
  /// In en, this message translates to:
  /// **'Reset password'**
  String get syncResetPasswordTitle;

  /// Intro of the password reset screen
  ///
  /// In en, this message translates to:
  /// **'Enter the household\'s email address. If it has an account, we\'ll send a code to set a new password.'**
  String get syncResetPasswordBody;

  /// Shown after requesting a reset code
  ///
  /// In en, this message translates to:
  /// **'If {email} has an account, a code is on its way. Setting a new password signs out every device; this one signs in again.'**
  String syncResetCodeSentBody(String email);

  /// Confirms the reset
  ///
  /// In en, this message translates to:
  /// **'Set new password'**
  String get syncResetPasswordBtn;

  /// Shown after a reset
  ///
  /// In en, this message translates to:
  /// **'Password changed. This device is signed in.'**
  String get syncPasswordResetDone;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'it'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'it':
      return AppLocalizationsIt();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
