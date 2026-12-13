// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Italian (`it`).
class AppLocalizationsIt extends AppLocalizations {
  AppLocalizationsIt([String locale = 'it']) : super(locale);

  @override
  String get cancelBtnLabel => 'Annulla';

  @override
  String get deleteBtnLabel => 'Elimina';

  @override
  String get editBtnLabel => 'Modifica';

  @override
  String get saveBtnLabel => 'Salva';

  @override
  String get addBtnLabel => 'Aggiungi';

  @override
  String get copyToClipboardBtnLabel => 'Copia';

  @override
  String get copiedToClipboardLabel => 'Copiato negli appunti!';

  @override
  String get retryBtnLabel => 'Riprova';

  @override
  String get dataLoadingLabel => 'Caricamento dati...';

  @override
  String get dataLoadError => 'Impossibile caricare i dati. Riprova.';

  @override
  String get persistenceSaveError =>
      'Impossibile salvare le modifiche. Riprova.';

  @override
  String get loyaltyCardsLabel => 'Carte Fedeltà';

  @override
  String get shoppingListLabel => 'Lista della Spesa';

  @override
  String get bottomNavLoyaltyCards => 'Carte';

  @override
  String get bottomNavShoppingList => 'Lista';

  @override
  String get welcomeMsgTitle => 'Benvenutə in Cardea!';

  @override
  String get welcomeMsgBody =>
      'L\'app è ancora in fase di sviluppo, quindi tieni presente che potrebbero esserci bug e funzionalità mancanti.';

  @override
  String get welcomeMsgHint =>
      'Suggerimento: puoi importare/esportare i tuoi dati nella pagina delle impostazioni per backup o trasferimento a un altro dispositivo.';

  @override
  String get welcomeMsgButton => 'Capito!';

  @override
  String get loyaltyCardSectionTitle => 'Le tue carte';

  @override
  String get loyaltyCardNewBtn => 'Aggiungi carta';

  @override
  String get loyaltyCardEmptyLabel => 'Mmmh... niente qui per ora!';

  @override
  String get loyaltyCardEmptyBtn =>
      'Tocca il pulsante + qui sotto per aggiungere la tua prima carta.';

  @override
  String get loyaltyCardSortBy => 'Ordina per';

  @override
  String get loyaltyCardSortByName => 'Nome';

  @override
  String get loyaltyCardSortByUsage => 'Più usate';

  @override
  String get loyaltyCardSearchBtn => 'Cerca';

  @override
  String get loyaltyCardSearchLabel => 'Cerca';

  @override
  String loyaltyCardEmptySearchResult(String searchTerm) {
    return 'Nessun risultato trovato per $searchTerm.';
  }

  @override
  String get loyaltyCardManagerScanLabel =>
      'Inquadra il codice a barre della tua carta';

  @override
  String get loyaltyCardManagerScanManually => 'Digita il numero della carta';

  @override
  String get loyaltyCardManagerScanManuallyHint =>
      'Niente codice a barre o non si legge?';

  @override
  String get loyaltyCardManagerFlashlight => 'Torcia';

  @override
  String get loyaltyCardManagerTitleNew => 'Aggiungi nuova carta';

  @override
  String get loyaltyCardManagerTitleEdit => 'Modifica carta';

  @override
  String get loyaltyCardManagerColorLabel => 'Scegli un colore';

  @override
  String get loyaltyCardManagerNameLabel => 'Nome della carta';

  @override
  String get loyaltyCardManagerBarcodeLabel => 'Numero della carta';

  @override
  String get loyaltyCardManagerMissingBarcode =>
      'Inserisci il numero della carta.';

  @override
  String loyaltyCardManagerInvalidBarcode(String format) {
    return 'Questo numero non è valido per $format.';
  }

  @override
  String get loyaltyCardManagerFormatLabel => 'Tipo di codice a barre';

  @override
  String get loyaltyCardManagerMissingName => 'Fornisci un nome per la carta';

  @override
  String get loyaltyCardDeleteConfirmTitle => 'Eliminare questa carta?';

  @override
  String get loyaltyCardDeleteConfirmBody =>
      'La carta verrà eliminata definitivamente.';

  @override
  String get settingsSectionTitle => 'Impostazioni';

  @override
  String get settingsImportExportBtn => 'Importa/Esporta Dati';

  @override
  String get settingsDarkTheme => 'Tema Scuro';

  @override
  String get settingsExportLabel => 'Esporta';

  @override
  String get settingsExportBtn => 'Esporta Dati';

  @override
  String get settingsExportInProgress => 'Esportazione in corso...';

  @override
  String get settingsExportSuccess => 'Dati esportati con successo!';

  @override
  String get settingsExportError =>
      'Esportazione dei dati non riuscita. Per favore riprova.';

  @override
  String get settingsImportLabel => 'Importa';

  @override
  String get settingsImportBtn => 'Seleziona file';

  @override
  String get settingsImportInProgress => 'Importazione in corso...';

  @override
  String get settingsImportSuccess => 'Dati importati con successo!';

  @override
  String get settingsImportError =>
      'Importazione dei dati non riuscita. Assicurati che il file sia valido.';

  @override
  String get settingsImportConfirmTitle => 'Sostituire i dati esistenti?';

  @override
  String get settingsImportConfirmBody =>
      'Sostituisci le raccolte selezionate su questo dispositivo. Se selezioni una raccolta con 0 elementi, verrà svuotata.';

  @override
  String get settingsImportConfirmAction => 'Importa';

  @override
  String get shoppingListSectionTitle => 'Lista della Spesa';

  @override
  String get shoppingListNewItemBtn => 'Aggiungi';

  @override
  String get shoppingListEmptyLabel => 'La tua lista della spesa è vuota!';

  @override
  String get shoppingListInputHint => 'Cosa devi comprare?';

  @override
  String shoppingListCompletedSectionTitle(int count) {
    return 'Completati ($count)';
  }

  @override
  String get shoppingListClearCompletedBtn => 'Cancella completati';

  @override
  String get shoppingListClearCompletedTitle =>
      'Cancellare gli elementi completati?';

  @override
  String get shoppingListClearCompletedBody =>
      'Gli elementi completati verranno eliminati definitivamente.';

  @override
  String get shoppingListAllDoneLabel => 'Hai completato la lista.';

  @override
  String get shoppingListNoCompletedLabel => 'Nessun articolo completato.';

  @override
  String get syncTitle => 'Sincronizzazione';

  @override
  String get syncHeadline => 'Sincronizza carte e lista della spesa';

  @override
  String get syncSubtitle =>
      'Condividi carte fedeltà e lista della spesa con tutta la famiglia, su tutti i suoi dispositivi.';

  @override
  String get syncLearnMore => 'Scopri di più';

  @override
  String get syncShowPassword => 'Mostra password';

  @override
  String get syncHidePassword => 'Nascondi password';

  @override
  String get syncLearnMoreTitle => 'Come funziona la sincronizzazione';

  @override
  String get syncStartBtn => 'Attiva la sincronizzazione';

  @override
  String get syncOwnServerBtn => 'Usa il mio server';

  @override
  String get syncStartQuestion => 'Come vuoi iniziare?';

  @override
  String syncUsingServer(String server) {
    return 'Server: $server';
  }

  @override
  String get syncNotAvailableNow =>
      'La sincronizzazione non è disponibile al momento. Controlla la connessione e riprova.';

  @override
  String get syncUpdateAppNeeded =>
      'Aggiorna Cardea per usare la sincronizzazione.';

  @override
  String get syncCreateHouseholdTitle => 'Crea una famiglia';

  @override
  String get syncCreateHouseholdBody =>
      'Inizia da qui se è il primo dispositivo della famiglia.';

  @override
  String get syncCreateHouseholdClosed =>
      'Al momento non è possibile creare nuove famiglie.';

  @override
  String get syncJoinOptionBody =>
      'Un altro dispositivo è già collegato? Inquadra il codice che mostra.';

  @override
  String get syncSignInOptionBody => 'Hai già un account della famiglia.';

  @override
  String get syncOwnServerTitle => 'Il tuo server';

  @override
  String get syncOwnServerBody =>
      'Connettiti a un server di sincronizzazione Cardea gestito da te o da qualcuno di cui ti fidi.';

  @override
  String get syncConnectBtn => 'Connetti';

  @override
  String get syncContinueWithServer => 'Continua con questo server';

  @override
  String get syncVersionsTitle => 'Versione';

  @override
  String get syncProtocolLabel => 'Protocollo di sincronizzazione';

  @override
  String syncProtocolValue(int server, int app) {
    return '$server (app: $app)';
  }

  @override
  String get syncFeaturesTitle => 'Funzioni';

  @override
  String get syncLimitsTitle => 'Limiti';

  @override
  String get syncServerMaxEditsLabel => 'Modifiche per richiesta';

  @override
  String get syncServerMaxRequestLabel => 'Dimensione richiesta';

  @override
  String get syncPasteInvitation => 'Incolla link di invito';

  @override
  String get syncIntroBody =>
      'Tutta la famiglia può vedere e modificare le carte e gli articoli della lista, anche quelli completati. Le modifiche offline si sincronizzano quando riapri l’app o torni online.';

  @override
  String get syncIntroLocal =>
      'Le preferenze e la frequenza d\'uso di ogni carta restano su questo dispositivo.';

  @override
  String get syncIntroOperator =>
      'Chi gestisce il servizio di sincronizzazione può leggere le tue carte e la lista della spesa.';

  @override
  String get syncServerAddressLabel => 'Indirizzo del server';

  @override
  String get syncServerAddressHint => 'sync.example.com';

  @override
  String get syncServerAddressInvalid =>
      'Inserisci un indirizzo HTTPS valido, ad esempio sync.example.com.';

  @override
  String get syncServerUnreachable =>
      'Impossibile raggiungere il server. Controlla l\'indirizzo e la connessione.';

  @override
  String get syncNotACardeaServer =>
      'Questo indirizzo non sembra un server di sincronizzazione Cardea.';

  @override
  String get syncServerUnavailable =>
      'Il server non è momentaneamente disponibile. Riprova più tardi.';

  @override
  String get syncRateLimited => 'Troppi tentativi. Riprova più tardi.';

  @override
  String syncRateLimitedSeconds(int seconds) {
    return 'Troppi tentativi. Riprova tra $seconds secondi.';
  }

  @override
  String get syncServerIncompatible =>
      'Questo server usa una versione di sincronizzazione diversa. Aggiorna Cardea o scegli un altro server.';

  @override
  String get syncServerCompatible => 'Server compatibile';

  @override
  String get syncServerVersionLabel => 'Versione del server';

  @override
  String get syncServerRegistrationLabel => 'Nuovi account';

  @override
  String get syncServerEmailVerificationLabel => 'Verifica dell\'email';

  @override
  String get syncServerPasswordResetLabel => 'Reimpostazione password';

  @override
  String get syncServerMaxDevicesLabel => 'Dispositivi per famiglia';

  @override
  String get syncServerMaxEntitiesLabel => 'Carte e articoli per famiglia';

  @override
  String get syncOpen => 'Aperti';

  @override
  String get syncClosed => 'Chiusi';

  @override
  String get syncOn => 'Attiva';

  @override
  String get syncOff => 'Disattiva';

  @override
  String get syncAvailable => 'Disponibile';

  @override
  String get syncUnavailable => 'Non disponibile';

  @override
  String get syncInvalidCredentials => 'Email o password non corretti.';

  @override
  String get syncInvalidCode =>
      'Il codice è errato o scaduto. Controllalo o richiedine uno nuovo.';

  @override
  String get syncEmailTaken =>
      'Esiste già un account con questa email. Accedi invece.';

  @override
  String get syncDeviceLimitReached =>
      'Questa famiglia ha raggiunto il limite di dispositivi. Scollega un dispositivo da un altro telefono, poi riprova.';

  @override
  String get syncFeatureDisabled => 'Questo server non offre questa opzione.';

  @override
  String get syncAccountDeleted => 'Questo account famiglia è stato eliminato.';

  @override
  String get syncInvalidRequest =>
      'Il server non ha accettato questi dati. Controllali e riprova.';

  @override
  String get syncDeviceNameAndroid => 'Telefono Android';

  @override
  String get syncDeviceNameIos => 'iPhone';

  @override
  String get syncEmailInvalid => 'Inserisci un indirizzo email valido.';

  @override
  String get syncPasswordLength => 'Usa da 8 a 128 caratteri.';

  @override
  String get syncDeviceNameLength =>
      'Inserisci un nome di massimo 80 caratteri.';

  @override
  String get syncEmailLabel => 'Email';

  @override
  String get syncPasswordLabel => 'Password';

  @override
  String get syncPasswordAgainLabel => 'Ripeti password';

  @override
  String get syncPasswordMismatch => 'Le password non coincidono.';

  @override
  String get syncSharedPasswordHint =>
      'Tutti in famiglia usano questa email e questa password per collegare i propri dispositivi.';

  @override
  String get syncDeviceNameLabel => 'Nome del dispositivo';

  @override
  String get syncDeviceNameHelp =>
      'Visibile alla tua famiglia nell\'elenco dei dispositivi.';

  @override
  String get syncSignInTitle => 'Accedi';

  @override
  String syncSignInBody(String server) {
    return 'Accedi all\'account della tua famiglia su $server.';
  }

  @override
  String get syncSignInBtn => 'Accedi';

  @override
  String get syncRegisterTitle => 'Crea account famiglia';

  @override
  String syncRegisterBody(String server) {
    return 'Crea un unico account per la tua famiglia su $server.';
  }

  @override
  String get syncCreateAccountBtn => 'Crea account famiglia';

  @override
  String get syncSendCodeBtn => 'Invia codice';

  @override
  String syncCodeSentBody(String email) {
    return 'Abbiamo inviato un codice a $email. Inseriscilo qui sotto. Se questo indirizzo ha già un account, l\'email spiega invece come accedere.';
  }

  @override
  String get syncCodeLabel => 'Codice ricevuto via email';

  @override
  String get syncCodeInvalid =>
      'Inserisci il codice di 8 caratteri ricevuto via email.';

  @override
  String get syncResendCodeBtn => 'Invia un nuovo codice';

  @override
  String get syncCodeResent => 'Nuovo codice inviato.';

  @override
  String get syncChangeEmailBtn => 'Usa un\'altra email';

  @override
  String get syncServerLabel => 'Server';

  @override
  String get syncSignOutBtn => 'Esci';

  @override
  String get syncSignOutTitle => 'Uscire dalla sincronizzazione?';

  @override
  String get syncSignOutBody =>
      'Questo dispositivo smette di sincronizzarsi. Le carte e la lista della spesa restano su questo dispositivo.';

  @override
  String get syncWrongPassword => 'La password non è corretta.';

  @override
  String get syncInvitationExpired =>
      'Questo invito non è valido, è già stato usato o è scaduto. Chiedine uno nuovo.';

  @override
  String get syncDevicesTitle => 'Dispositivi';

  @override
  String get syncThisDevice => 'Questo dispositivo';

  @override
  String syncDeviceLastActive(String date) {
    return 'Ultima attività: $date';
  }

  @override
  String get syncRenameDeviceTitle => 'Rinomina questo dispositivo';

  @override
  String get syncDisconnectBtn => 'Scollega';

  @override
  String syncDisconnectDeviceTitle(String name) {
    return 'Scollegare $name?';
  }

  @override
  String get syncDisconnectDeviceBody =>
      'Quel dispositivo smette di sincronizzarsi ma conserva i suoi dati. Inserisci la password della famiglia per confermare.';

  @override
  String get syncDisconnectOthersTitle =>
      'Scollega tutti gli altri dispositivi';

  @override
  String get syncDisconnectOthersBody =>
      'Tutti gli altri dispositivi smettono di sincronizzarsi ma conservano i loro dati. Gli inviti aperti non funzioneranno più. Inserisci la password della famiglia per confermare.';

  @override
  String get syncAddDeviceTitle => 'Aggiungi un dispositivo';

  @override
  String get syncAddDeviceBody =>
      'Inserisci la password della famiglia per creare un invito monouso.';

  @override
  String get syncCreateInvitationBtn => 'Crea invito';

  @override
  String get syncInvitationBody =>
      'Sull\'altro dispositivo apri Cardea, vai in Impostazioni → Sincronizzazione → Attiva la sincronizzazione → Unisciti a una famiglia e inquadra questo codice. In alternativa puoi inviare il link.';

  @override
  String syncInvitationExpires(String time) {
    return 'Valido una sola volta, fino alle $time.';
  }

  @override
  String get syncCopyLinkBtn => 'Copia link';

  @override
  String get syncInvitationLinkWarning =>
      'Chiunque abbia questo link può unirsi alla tua famiglia finché non viene usato o scade. Condividilo solo con persone di cui ti fidi.';

  @override
  String get syncJoinTitle => 'Unisciti a una famiglia';

  @override
  String get syncJoinBody =>
      'Per creare un invito, su un dispositivo già collegato apri Impostazioni → Sincronizzazione → Aggiungi un dispositivo.';

  @override
  String get syncScanInvitationBtn => 'Scansiona codice QR';

  @override
  String get syncInvitationLinkLabel => 'Link di invito';

  @override
  String get syncInvitationInvalid => 'Questo non è un invito Cardea.';

  @override
  String get syncContinueBtn => 'Continua';

  @override
  String syncJoinConfirmTitle(String server) {
    return 'Unirsi alla famiglia su $server?';
  }

  @override
  String get syncJoinBtn => 'Unisciti';

  @override
  String get syncAlreadyLinked =>
      'Questo dispositivo è già collegato a una famiglia. Esci da Impostazioni > Sincronizzazione prima di unirti a un\'altra.';

  @override
  String get syncJoined => 'Questo dispositivo ora è collegato.';

  @override
  String get syncSessionRevokedNotice =>
      'Il server ha disconnesso questo dispositivo. I tuoi dati sono ancora qui. Accedi di nuovo per riprendere la sincronizzazione.';

  @override
  String get syncAccountDeletedNotice =>
      'L\'account della famiglia è stato eliminato. I tuoi dati sono ancora su questo dispositivo.';

  @override
  String get syncStatusPaused => 'Sincronizzazione in pausa';

  @override
  String get syncStatusConnecting => 'Connessione…';

  @override
  String get syncStatusUpToDate => 'Aggiornato';

  @override
  String get syncStatusOffline =>
      'Offline. Le modifiche restano su questo dispositivo e si sincronizzano quando torna la connessione.';

  @override
  String get syncStatusNeedsChoice =>
      'Scegli come unire i dati locali con quelli della famiglia.';

  @override
  String get syncStripOffline =>
      'Offline: le modifiche verranno sincronizzate più tardi';

  @override
  String get syncStripRefused =>
      'Alcune modifiche non sono state sincronizzate';

  @override
  String get syncStripAttention =>
      'La sincronizzazione richiede la tua attenzione';

  @override
  String get syncStatusSyncing => 'Sincronizzazione in corso…';

  @override
  String get syncUndoDeletionBody =>
      'Annulla l’eliminazione e ripristina l’ultima copia della famiglia salvata su questo dispositivo.';

  @override
  String get syncRestoreBody =>
      'Perderai le modifiche non sincronizzate. Vedrai l’ultima copia della famiglia salvata su questo dispositivo.';

  @override
  String get syncDismissBody =>
      'Questa voce è già assente da entrambe le copie. Rimuovere l’eliminazione non sincronizzata?';

  @override
  String get syncDeleteLocalBody =>
      'Su questo dispositivo non è disponibile una copia della famiglia. Potresti eliminare definitivamente l’unica copia.';

  @override
  String get syncRefusedChanged =>
      'Questa voce è cambiata. Controllala di nuovo.';

  @override
  String get syncDismissBtn => 'Chiudi';

  @override
  String get syncDeleteLocalBtn => 'Elimina copia locale';

  @override
  String get syncRefusedDeletion =>
      'Eliminazione non riuscita. Riprova per eliminare la voce per tutti o ripristinala qui.';

  @override
  String get syncRetryDeletion => 'Riprova a eliminare';

  @override
  String get syncRefusedRemoved =>
      'La famiglia ha eliminato questa voce. Le modifiche restano qui. Per condividerla di nuovo, aggiungi una nuova voce.';

  @override
  String get syncRefusedTitle => 'Modifiche non sincronizzate';

  @override
  String get syncRefusedBody =>
      'Queste modifiche sono salvate solo su questo dispositivo.';

  @override
  String get syncRefusedLimit =>
      'La famiglia ha raggiunto il limite. Elimina una carta o un articolo non necessario e riprova.';

  @override
  String get syncRefusedTooLarge =>
      'Questa voce è troppo grande. Accorciala e riprova.';

  @override
  String get syncRefusedInvalid =>
      'Il server ha rifiutato questa voce. Controlla i dati e riprova.';

  @override
  String get syncDiscardBtn => 'Ripristina versione della famiglia';

  @override
  String get syncDeletedEntry => 'Elemento eliminato';

  @override
  String get settingsImportConfirmSyncedBody =>
      'I dati della famiglia resteranno invariati. Controlla i dati importati in Impostazioni → Sincronizzazione prima di condividerli.';

  @override
  String get settingsImportUnsent =>
      'Le modifiche non sincronizzate in queste raccolte andranno perse. Per conservarle, annulla ed esporta prima una copia.';

  @override
  String get settingsImportPending =>
      'Dati importati sul dispositivo. Quando sei online, apri Impostazioni → Sincronizzazione per unire i dati.';

  @override
  String get firstSyncReviewChanged =>
      'I dati sono cambiati durante la verifica. Controlla i dati aggiornati prima di continuare.';

  @override
  String get firstSyncImportBody =>
      'Scegli come unire i dati importati con quelli della famiglia. Unendoli potresti ripristinare elementi eliminati in precedenza. Se esci ora, i dati importati rimarranno sul dispositivo per una verifica successiva.';

  @override
  String get firstSyncTitle => 'Unisci i tuoi dati';

  @override
  String get firstSyncBody =>
      'Scegli cosa fare con i dati su questo dispositivo. Unendoli potresti ripristinare elementi già eliminati dalla famiglia. Non cambia nulla finché non continui.';

  @override
  String firstSyncCounts(int local, int household) {
    return 'Su questo dispositivo: $local · Nella famiglia: $household';
  }

  @override
  String get firstSyncMerge => 'Unisci';

  @override
  String get firstSyncMergeCards =>
      'Aggiungi le carte di questo dispositivo che la famiglia non ha. Le carte identiche vengono tenute una volta sola.';

  @override
  String get firstSyncMergeItems =>
      'Aggiungi gli articoli di questo dispositivo che la famiglia non ha. Gli articoli con lo stesso nome vengono tenuti una volta sola e restano da comprare se lo è almeno una copia.';

  @override
  String get firstSyncUseHousehold => 'Usa i dati della famiglia';

  @override
  String get firstSyncUseHouseholdBody =>
      'Rimuovi la copia di questo dispositivo e usa quella della famiglia.';

  @override
  String firstSyncSimilarCards(String cards) {
    return 'Somiglia a questa carta della famiglia:\n$cards';
  }

  @override
  String get firstSyncAddCard => 'Aggiungi anche la mia';

  @override
  String get firstSyncEditCard => 'Modifica e aggiungi';

  @override
  String get firstSyncDiscardCard => 'Scarta la mia';

  @override
  String get firstSyncDecideCards =>
      'Prima scegli cosa fare con ogni carta simile.';

  @override
  String get firstSyncRemoveTitle => 'Rimuovere dati da questo dispositivo?';

  @override
  String firstSyncRemoveBody(int cards, int items) {
    return '$cards carte e $items articoli verranno rimossi da questo dispositivo. L\'operazione non può essere annullata.';
  }

  @override
  String get firstSyncRemoveBtn => 'Rimuovi e continua';

  @override
  String get syncAccountTitle => 'Account della famiglia';

  @override
  String get syncChangePasswordTitle => 'Cambia password';

  @override
  String get syncChangePasswordBody =>
      'La famiglia condivide un\'unica password. I dispositivi che restano connessi continuano a sincronizzarsi.';

  @override
  String get syncCurrentPasswordLabel => 'Password attuale';

  @override
  String get syncNewPasswordLabel => 'Nuova password';

  @override
  String get syncDisconnectOthersOption => 'Disconnetti gli altri dispositivi';

  @override
  String get syncDisconnectOthersOptionBody =>
      'Potranno accedere di nuovo con la nuova password.';

  @override
  String get syncChangePasswordBtn => 'Cambia password';

  @override
  String get syncPasswordChanged => 'Password cambiata';

  @override
  String get syncChangeEmailTitle => 'Cambia email';

  @override
  String get syncChangeEmailBody =>
      'Inserisci il nuovo indirizzo email della famiglia e la password.';

  @override
  String get syncNewEmailLabel => 'Nuova email';

  @override
  String syncEmailCodeSentBody(String email) {
    return 'Abbiamo inviato un codice a $email. L\'indirizzo attuale resta valido finché non confermi quello nuovo.';
  }

  @override
  String get syncConfirmEmailBtn => 'Conferma email';

  @override
  String get syncEmailChanged => 'Email cambiata';

  @override
  String get syncDeleteAccountTitle => 'Elimina l\'account della famiglia';

  @override
  String get syncDeleteAccountBody =>
      'Le carte e la lista della spesa sincronizzate verranno eliminate dal server e tutti i dispositivi verranno disconnessi. Ogni dispositivo conserva la propria copia. L\'operazione non può essere annullata. Inserisci la password per confermare.';

  @override
  String get syncDeleteAccountBtn => 'Elimina account';

  @override
  String get syncForgotPasswordBtn => 'Password dimenticata?';

  @override
  String get syncResetPasswordTitle => 'Reimposta password';

  @override
  String get syncResetPasswordBody =>
      'Inserisci l\'indirizzo email della famiglia. Se ha un account, invieremo un codice per impostare una nuova password.';

  @override
  String syncResetCodeSentBody(String email) {
    return 'Se $email ha un account, il codice è in arrivo. Impostare una nuova password disconnette tutti i dispositivi; questo accederà di nuovo.';
  }

  @override
  String get syncResetPasswordBtn => 'Imposta nuova password';

  @override
  String get syncPasswordResetDone =>
      'Password cambiata. Questo dispositivo ha effettuato l\'accesso.';
}
