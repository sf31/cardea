// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get cancelBtnLabel => 'Cancel';

  @override
  String get deleteBtnLabel => 'Delete';

  @override
  String get editBtnLabel => 'Edit';

  @override
  String get saveBtnLabel => 'Save';

  @override
  String get addBtnLabel => 'Add';

  @override
  String get copyToClipboardBtnLabel => 'Copy';

  @override
  String get copiedToClipboardLabel => 'Copied to clipboard';

  @override
  String get retryBtnLabel => 'Retry';

  @override
  String get dataLoadingLabel => 'Loading data...';

  @override
  String get dataLoadError => 'Unable to load your data. Please try again.';

  @override
  String get persistenceSaveError =>
      'Unable to save changes. Please try again.';

  @override
  String get loyaltyCardsLabel => 'Loyalty Cards';

  @override
  String get shoppingListLabel => 'Shopping List';

  @override
  String get bottomNavLoyaltyCards => 'Cards';

  @override
  String get bottomNavShoppingList => 'Shopping';

  @override
  String get welcomeMsgTitle => 'Welcome to Cardea!';

  @override
  String get welcomeMsgBody =>
      'This app is still under development, so please be aware of potential bugs and missing features.';

  @override
  String get welcomeMsgHint =>
      'Hint: you can import/export your data in the settings page for backup or transfer to another device.';

  @override
  String get welcomeMsgButton => 'Got it!';

  @override
  String get loyaltyCardSectionTitle => 'Your Cards';

  @override
  String get loyaltyCardNewBtn => 'New Card';

  @override
  String get loyaltyCardEmptyLabel => 'Mmmh... nothing here yet!';

  @override
  String get loyaltyCardEmptyBtn =>
      'Tap the + button below to add your first Card.';

  @override
  String get loyaltyCardSortBy => 'Sort by';

  @override
  String get loyaltyCardSortByName => 'Name';

  @override
  String get loyaltyCardSortByUsage => 'Most used';

  @override
  String get loyaltyCardSearchBtn => 'Search';

  @override
  String get loyaltyCardSearchLabel => 'Find a Card';

  @override
  String loyaltyCardEmptySearchResult(String searchTerm) {
    return 'No results found for $searchTerm.';
  }

  @override
  String get loyaltyCardManagerScanLabel =>
      'Point the camera at the barcode on your card';

  @override
  String get loyaltyCardManagerScanManually => 'Type the card number';

  @override
  String get loyaltyCardManagerScanManuallyHint =>
      'No barcode, or it won\'t scan?';

  @override
  String get loyaltyCardManagerFlashlight => 'Flashlight';

  @override
  String get loyaltyCardManagerTitleNew => 'Add New Card';

  @override
  String get loyaltyCardManagerTitleEdit => 'Edit Card';

  @override
  String get loyaltyCardManagerColorLabel => 'Pick a color';

  @override
  String get loyaltyCardManagerNameLabel => 'Card Name';

  @override
  String get loyaltyCardManagerBarcodeLabel => 'Card number';

  @override
  String get loyaltyCardManagerMissingBarcode =>
      'Please enter the card number.';

  @override
  String loyaltyCardManagerInvalidBarcode(String format) {
    return 'This number is not valid for $format.';
  }

  @override
  String get loyaltyCardManagerFormatLabel => 'Barcode type';

  @override
  String get loyaltyCardManagerMissingName =>
      'Please provide a name for the card.';

  @override
  String get loyaltyCardDeleteConfirmTitle => 'Delete this card?';

  @override
  String get loyaltyCardDeleteConfirmBody =>
      'This card will be permanently deleted.';

  @override
  String get settingsSectionTitle => 'Settings';

  @override
  String get settingsImportExportBtn => 'Import/Export Data';

  @override
  String get settingsDarkTheme => 'Dark Theme';

  @override
  String get settingsExportLabel => 'Export';

  @override
  String get settingsExportBtn => 'Export Data';

  @override
  String get settingsExportInProgress => 'Exporting...';

  @override
  String get settingsExportSuccess => 'Data exported successfully!';

  @override
  String get settingsExportError => 'Failed to export data. Please try again.';

  @override
  String get settingsImportLabel => 'Import';

  @override
  String get settingsImportBtn => 'Select file';

  @override
  String get settingsImportInProgress => 'Importing...';

  @override
  String get settingsImportSuccess => 'Data imported successfully!';

  @override
  String get settingsImportError =>
      'Failed to import data. Please ensure the file is valid.';

  @override
  String get settingsImportConfirmTitle => 'Replace existing data?';

  @override
  String get settingsImportConfirmBody =>
      'Replace the selected collections on this device. Selecting a collection with 0 entries clears it.';

  @override
  String get settingsImportConfirmAction => 'Import';

  @override
  String get shoppingListSectionTitle => 'Shopping List';

  @override
  String get shoppingListNewItemBtn => 'New Item';

  @override
  String get shoppingListEmptyLabel => 'Your shopping list is empty!';

  @override
  String get shoppingListInputHint => 'What do you need to buy?';

  @override
  String shoppingListCompletedSectionTitle(int count) {
    return 'Completed ($count)';
  }

  @override
  String get shoppingListClearCompletedBtn => 'Clear completed';

  @override
  String get shoppingListClearCompletedTitle => 'Clear completed items?';

  @override
  String get shoppingListClearCompletedBody =>
      'Completed items will be permanently deleted.';

  @override
  String get shoppingListAllDoneLabel => 'Everything is checked off.';

  @override
  String get shoppingListNoCompletedLabel => 'No completed items.';

  @override
  String get syncTitle => 'Sync';

  @override
  String get syncHeadline => 'Sync your cards and shopping list';

  @override
  String get syncSubtitle =>
      'Share loyalty cards and the shopping list with everyone in your household, on all their devices.';

  @override
  String get syncLearnMore => 'Learn more';

  @override
  String get syncShowPassword => 'Show password';

  @override
  String get syncHidePassword => 'Hide password';

  @override
  String get syncLearnMoreTitle => 'How sync works';

  @override
  String get syncStartBtn => 'Turn on sync';

  @override
  String get syncOwnServerBtn => 'Use my own server';

  @override
  String get syncStartQuestion => 'How do you want to start?';

  @override
  String syncUsingServer(String server) {
    return 'Server: $server';
  }

  @override
  String get syncNotAvailableNow =>
      'Sync isn\'t available right now. Check your connection and try again.';

  @override
  String get syncUpdateAppNeeded => 'Update Cardea to use sync.';

  @override
  String get syncCreateHouseholdTitle => 'Create a household';

  @override
  String get syncCreateHouseholdBody =>
      'Start here if this is your household\'s first device.';

  @override
  String get syncCreateHouseholdClosed =>
      'New households can\'t be created right now.';

  @override
  String get syncJoinOptionBody =>
      'Another device already syncs? Scan the code it shows.';

  @override
  String get syncSignInOptionBody => 'You already have a household account.';

  @override
  String get syncOwnServerTitle => 'Your own server';

  @override
  String get syncOwnServerBody =>
      'Connect to a Cardea sync server that you, or someone you trust, runs.';

  @override
  String get syncConnectBtn => 'Connect';

  @override
  String get syncContinueWithServer => 'Continue with this server';

  @override
  String get syncVersionsTitle => 'Version';

  @override
  String get syncProtocolLabel => 'Sync protocol';

  @override
  String syncProtocolValue(int server, int app) {
    return '$server (app: $app)';
  }

  @override
  String get syncFeaturesTitle => 'Features';

  @override
  String get syncLimitsTitle => 'Limits';

  @override
  String get syncServerMaxEditsLabel => 'Changes per request';

  @override
  String get syncServerMaxRequestLabel => 'Request size';

  @override
  String get syncPasteInvitation => 'Paste invitation link';

  @override
  String get syncIntroBody =>
      'Everyone in your household can see and edit all cards and shopping items, including completed ones. Offline changes sync when you reopen the app or reconnect.';

  @override
  String get syncIntroLocal =>
      'Preferences and how often you use each card stay on this device.';

  @override
  String get syncIntroOperator =>
      'Whoever runs the sync service can read your cards and shopping list.';

  @override
  String get syncServerAddressLabel => 'Server address';

  @override
  String get syncServerAddressHint => 'sync.example.com';

  @override
  String get syncServerAddressInvalid =>
      'Enter a valid HTTPS address, such as sync.example.com.';

  @override
  String get syncServerUnreachable =>
      'Can\'t reach the server. Check the address and your connection.';

  @override
  String get syncNotACardeaServer =>
      'This address doesn\'t look like a Cardea sync server.';

  @override
  String get syncServerUnavailable =>
      'The server is temporarily unavailable. Try again later.';

  @override
  String get syncRateLimited => 'Too many attempts. Try again later.';

  @override
  String syncRateLimitedSeconds(int seconds) {
    return 'Too many attempts. Try again in $seconds seconds.';
  }

  @override
  String get syncServerIncompatible =>
      'This server uses a different sync version. Update Cardea or choose another server.';

  @override
  String get syncServerCompatible => 'Compatible server';

  @override
  String get syncServerVersionLabel => 'Server version';

  @override
  String get syncServerRegistrationLabel => 'New accounts';

  @override
  String get syncServerEmailVerificationLabel => 'Email verification';

  @override
  String get syncServerPasswordResetLabel => 'Password reset';

  @override
  String get syncServerMaxDevicesLabel => 'Devices per household';

  @override
  String get syncServerMaxEntitiesLabel => 'Cards and items per household';

  @override
  String get syncOpen => 'Open';

  @override
  String get syncClosed => 'Closed';

  @override
  String get syncOn => 'On';

  @override
  String get syncOff => 'Off';

  @override
  String get syncAvailable => 'Available';

  @override
  String get syncUnavailable => 'Not available';

  @override
  String get syncInvalidCredentials => 'Email or password is incorrect.';

  @override
  String get syncInvalidCode =>
      'This code is wrong or has expired. Check it or ask for a new one.';

  @override
  String get syncEmailTaken =>
      'This email already has an account. Sign in instead.';

  @override
  String get syncDeviceLimitReached =>
      'This household has reached its device limit. Disconnect a device from another phone, then try again.';

  @override
  String get syncFeatureDisabled => 'This server doesn\'t offer this option.';

  @override
  String get syncAccountDeleted => 'This household account has been deleted.';

  @override
  String get syncInvalidRequest =>
      'The server didn\'t accept these details. Check them and try again.';

  @override
  String get syncDeviceNameAndroid => 'Android phone';

  @override
  String get syncDeviceNameIos => 'iPhone';

  @override
  String get syncEmailInvalid => 'Enter a valid email address.';

  @override
  String get syncPasswordLength => 'Use 8 to 128 characters.';

  @override
  String get syncDeviceNameLength => 'Enter a name of up to 80 characters.';

  @override
  String get syncEmailLabel => 'Email';

  @override
  String get syncPasswordLabel => 'Password';

  @override
  String get syncPasswordAgainLabel => 'Repeat password';

  @override
  String get syncPasswordMismatch => 'The passwords don\'t match.';

  @override
  String get syncSharedPasswordHint =>
      'Everyone in your household uses this email and password to connect their devices.';

  @override
  String get syncDeviceNameLabel => 'Device name';

  @override
  String get syncDeviceNameHelp =>
      'Shown to your household in the device list.';

  @override
  String get syncSignInTitle => 'Sign in';

  @override
  String syncSignInBody(String server) {
    return 'Sign in to your household account on $server.';
  }

  @override
  String get syncSignInBtn => 'Sign in';

  @override
  String get syncRegisterTitle => 'Create household account';

  @override
  String syncRegisterBody(String server) {
    return 'Create one account for your household on $server.';
  }

  @override
  String get syncCreateAccountBtn => 'Create household account';

  @override
  String get syncSendCodeBtn => 'Send code';

  @override
  String syncCodeSentBody(String email) {
    return 'We sent a code to $email. Enter it below. If this address already has an account, the email explains how to sign in instead.';
  }

  @override
  String get syncCodeLabel => 'Code from the email';

  @override
  String get syncCodeInvalid => 'Enter the 8-character code from the email.';

  @override
  String get syncResendCodeBtn => 'Send a new code';

  @override
  String get syncCodeResent => 'New code sent.';

  @override
  String get syncChangeEmailBtn => 'Use a different email';

  @override
  String get syncServerLabel => 'Server';

  @override
  String get syncSignOutBtn => 'Sign out';

  @override
  String get syncSignOutTitle => 'Sign out of sync?';

  @override
  String get syncSignOutBody =>
      'This device stops syncing. Your cards and shopping list stay on this device.';

  @override
  String get syncWrongPassword => 'The password is incorrect.';

  @override
  String get syncInvitationExpired =>
      'This invitation is invalid, already used or expired. Ask for a new one.';

  @override
  String get syncDevicesTitle => 'Devices';

  @override
  String get syncThisDevice => 'This device';

  @override
  String syncDeviceLastActive(String date) {
    return 'Last active $date';
  }

  @override
  String get syncRenameDeviceTitle => 'Rename this device';

  @override
  String get syncDisconnectBtn => 'Disconnect';

  @override
  String syncDisconnectDeviceTitle(String name) {
    return 'Disconnect $name?';
  }

  @override
  String get syncDisconnectDeviceBody =>
      'That device stops syncing but keeps its data. Enter the household password to confirm.';

  @override
  String get syncDisconnectOthersTitle => 'Disconnect all other devices';

  @override
  String get syncDisconnectOthersBody =>
      'Every other device stops syncing but keeps its data. Open invitations stop working. Enter the household password to confirm.';

  @override
  String get syncAddDeviceTitle => 'Add a device';

  @override
  String get syncAddDeviceBody =>
      'Enter the household password to create a single-use invitation.';

  @override
  String get syncCreateInvitationBtn => 'Create invitation';

  @override
  String get syncInvitationBody =>
      'On the other device, open Cardea, go to Settings → Sync → Turn on sync → Join a household and scan this code. You can also send the link instead.';

  @override
  String syncInvitationExpires(String time) {
    return 'Works once, until $time.';
  }

  @override
  String get syncCopyLinkBtn => 'Copy link';

  @override
  String get syncInvitationLinkWarning =>
      'Anyone with this link can join your household until it is used or expires. Share it only with people you trust.';

  @override
  String get syncJoinTitle => 'Join a household';

  @override
  String get syncJoinBody =>
      'On a connected device, open Settings → Sync → Add a device to create an invitation.';

  @override
  String get syncScanInvitationBtn => 'Scan QR code';

  @override
  String get syncInvitationLinkLabel => 'Invitation link';

  @override
  String get syncInvitationInvalid => 'This is not a Cardea invitation.';

  @override
  String get syncContinueBtn => 'Continue';

  @override
  String syncJoinConfirmTitle(String server) {
    return 'Join the household on $server?';
  }

  @override
  String get syncJoinBtn => 'Join';

  @override
  String get syncAlreadyLinked =>
      'This device is already connected to a household. Sign out in Settings > Sync before joining another.';

  @override
  String get syncJoined => 'This device is now connected.';

  @override
  String get syncSessionRevokedNotice =>
      'This device was signed out by the server. Your data is still here. Sign in again to resume syncing.';

  @override
  String get syncAccountDeletedNotice =>
      'The household account was deleted. Your data is still on this device.';

  @override
  String get syncStatusPaused => 'Sync paused';

  @override
  String get syncStatusConnecting => 'Connecting…';

  @override
  String get syncStatusUpToDate => 'Up to date';

  @override
  String get syncStatusOffline =>
      'Offline. Changes are kept on this device and sync when the connection is back.';

  @override
  String get syncStatusNeedsChoice =>
      'Review how to combine local and household data.';

  @override
  String get syncStripOffline => 'Offline: changes will sync later';

  @override
  String get syncStripRefused => 'Some changes weren\'t synced';

  @override
  String get syncStripAttention => 'Sync needs your attention';

  @override
  String get syncStatusSyncing => 'Syncing…';

  @override
  String get syncUndoDeletionBody =>
      'Cancel the deletion and restore the last household copy saved on this device.';

  @override
  String get syncRestoreBody =>
      'You’ll lose your unsynced changes. This device will show the last household copy saved here.';

  @override
  String get syncDismissBody =>
      'This entry is already missing from both copies. Clear the unsynced deletion?';

  @override
  String get syncDeleteLocalBody =>
      'No household copy is available on this device. You may permanently delete the only copy.';

  @override
  String get syncRefusedChanged => 'This entry changed. Review it again.';

  @override
  String get syncDismissBtn => 'Dismiss';

  @override
  String get syncDeleteLocalBtn => 'Delete local copy';

  @override
  String get syncRefusedDeletion =>
      'The deletion failed. Retry to delete it for everyone, or restore it here.';

  @override
  String get syncRetryDeletion => 'Retry deletion';

  @override
  String get syncRefusedRemoved =>
      'The household deleted this entry. Its changes are kept here. To share it again, add a new entry.';

  @override
  String get syncRefusedTitle => 'Changes not synced';

  @override
  String get syncRefusedBody => 'These changes are saved on this device only.';

  @override
  String get syncRefusedLimit =>
      'The household is full. Remove an unneeded card or item, then retry.';

  @override
  String get syncRefusedTooLarge =>
      'This entry is too large. Shorten it and retry.';

  @override
  String get syncRefusedInvalid =>
      'The server rejected this entry. Check its details and retry.';

  @override
  String get syncDiscardBtn => 'Restore household version';

  @override
  String get syncDeletedEntry => 'Deleted entry';

  @override
  String get settingsImportConfirmSyncedBody =>
      'Your household data stays unchanged. Review the import in Settings → Sync before sharing it.';

  @override
  String get settingsImportUnsent =>
      'Unsynced changes in these collections will be lost. Cancel and export a copy first to keep them.';

  @override
  String get settingsImportPending =>
      'Imported on this device. Open Settings → Sync when online to combine your data.';

  @override
  String get firstSyncReviewChanged =>
      'The data changed during review. Check the latest data before continuing.';

  @override
  String get firstSyncImportBody =>
      'Choose how to combine your import with household data. Merging can bring back previously deleted entries. If you leave now, the import stays on this device for later review.';

  @override
  String get firstSyncTitle => 'Combine your data';

  @override
  String get firstSyncBody =>
      'Choose what to do with the data on this device. Merging can bring back entries the household previously deleted. Nothing changes until you continue.';

  @override
  String firstSyncCounts(int local, int household) {
    return 'On this device: $local · In the household: $household';
  }

  @override
  String get firstSyncMerge => 'Merge';

  @override
  String get firstSyncMergeCards =>
      'Add this device\'s cards that the household doesn\'t have. Identical cards are kept once.';

  @override
  String get firstSyncMergeItems =>
      'Add this device\'s items that the household doesn\'t have. Items with the same name are kept once, and stay on the list if either copy still needs buying.';

  @override
  String get firstSyncUseHousehold => 'Use household data';

  @override
  String get firstSyncUseHouseholdBody =>
      'Remove this device\'s copy and use the household\'s.';

  @override
  String firstSyncSimilarCards(String cards) {
    return 'Looks like this household card:\n$cards';
  }

  @override
  String get firstSyncAddCard => 'Add mine too';

  @override
  String get firstSyncEditCard => 'Edit, then add';

  @override
  String get firstSyncDiscardCard => 'Discard mine';

  @override
  String get firstSyncDecideCards =>
      'Choose what to do with each similar card first.';

  @override
  String get firstSyncRemoveTitle => 'Remove data from this device?';

  @override
  String firstSyncRemoveBody(int cards, int items) {
    return '$cards cards and $items items will be removed from this device. This can\'t be undone.';
  }

  @override
  String get firstSyncRemoveBtn => 'Remove and continue';

  @override
  String get syncAccountTitle => 'Household account';

  @override
  String get syncChangePasswordTitle => 'Change password';

  @override
  String get syncChangePasswordBody =>
      'The household shares one password. Devices that stay signed in keep syncing.';

  @override
  String get syncCurrentPasswordLabel => 'Current password';

  @override
  String get syncNewPasswordLabel => 'New password';

  @override
  String get syncDisconnectOthersOption => 'Sign out other devices';

  @override
  String get syncDisconnectOthersOptionBody =>
      'They can sign in again with the new password.';

  @override
  String get syncChangePasswordBtn => 'Change password';

  @override
  String get syncPasswordChanged => 'Password changed';

  @override
  String get syncChangeEmailTitle => 'Change email';

  @override
  String get syncChangeEmailBody =>
      'Enter the household\'s new email address and the password.';

  @override
  String get syncNewEmailLabel => 'New email';

  @override
  String syncEmailCodeSentBody(String email) {
    return 'We sent a code to $email. The current address keeps working until you confirm the new one.';
  }

  @override
  String get syncConfirmEmailBtn => 'Confirm email';

  @override
  String get syncEmailChanged => 'Email changed';

  @override
  String get syncDeleteAccountTitle => 'Delete household account';

  @override
  String get syncDeleteAccountBody =>
      'This deletes the household\'s synced cards and shopping list from the server and signs out every device. Each device keeps its own copy. This can\'t be undone. Enter the password to confirm.';

  @override
  String get syncDeleteAccountBtn => 'Delete account';

  @override
  String get syncForgotPasswordBtn => 'Forgot your password?';

  @override
  String get syncResetPasswordTitle => 'Reset password';

  @override
  String get syncResetPasswordBody =>
      'Enter the household\'s email address. If it has an account, we\'ll send a code to set a new password.';

  @override
  String syncResetCodeSentBody(String email) {
    return 'If $email has an account, a code is on its way. Setting a new password signs out every device; this one signs in again.';
  }

  @override
  String get syncResetPasswordBtn => 'Set new password';

  @override
  String get syncPasswordResetDone =>
      'Password changed. This device is signed in.';
}
