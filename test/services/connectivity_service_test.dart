import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/services/connectivity_service.dart';

/// Tests for the connectivity service: OCR gating by metered/wifi-only state,
/// offline handling and connection presentation labels/icons/severity.
void main() {
  group('OCR gating', () {
    test('wifi-only defers only when definitely metered', () {
      expect(shouldDeferOcr(wifiOnly: false, onWifi: false), isFalse);
      expect(shouldDeferOcr(wifiOnly: true, onWifi: null), isFalse);
      expect(shouldDeferOcr(wifiOnly: true, onWifi: true), isFalse);
      expect(shouldDeferOcr(wifiOnly: true, onWifi: false), isTrue);
    });

    test('canProcessOcr mirrors the deferral plus offline', () {
      expect(canProcessOcr(ocrOnWifiOnly: false, onWifi: false, online: true), isTrue);
      expect(canProcessOcr(ocrOnWifiOnly: true, onWifi: false, online: true), isFalse);
      expect(canProcessOcr(ocrOnWifiOnly: true, onWifi: null, online: true), isTrue);
      expect(canProcessOcr(ocrOnWifiOnly: false, onWifi: true, online: false), isFalse);
      expect(
        canProcessOcr(ocrOnWifiOnly: true, onWifi: false, online: true),
        isNot(connectionBlocksWifiOnlyScan(ocrOnWifiOnly: true, onWifi: false, online: true)),
      );
    });

    test('metered detection needs a known non-wifi connection', () {
      expect(isMeteredConnection(onWifi: false, online: true), isTrue);
      expect(isMeteredConnection(onWifi: true, online: true), isFalse);
      expect(isMeteredConnection(onWifi: null, online: true), isFalse);
      expect(isMeteredConnection(onWifi: false, online: false), isFalse);
    });
  });

  group('connection presentation', () {
    test('labels and icons cover unknown, offline and connected', () {
      expect(connectivityLabel(onWifi: null, online: false), 'Offline');
      expect(connectivityLabel(onWifi: null, online: true), 'Checking connection…');
      expect(connectivityLabel(onWifi: true, online: true), 'Wi-Fi');
      expect(connectivityLabel(onWifi: false, online: true), 'Mobile data');

      expect(connectivityIconName(onWifi: null, online: false), 'wifi_off');
      expect(connectivityIconName(onWifi: null, online: true), 'sync');
      expect(connectivityIconName(onWifi: true, online: true), 'wifi');
      expect(connectivityIconName(onWifi: false, online: true), 'signal_cellular_alt');
    });

    test('severity and chip labels agree', () {
      expect(connectionSeverity(onWifi: null, online: false), ConnectionSeverity.offline);
      expect(connectionSeverity(onWifi: null, online: true), ConnectionSeverity.unknown);
      expect(connectionSeverity(onWifi: true, online: true), ConnectionSeverity.unmetered);
      expect(connectionSeverity(onWifi: false, online: true), ConnectionSeverity.metered);

      expect(ConnectionSeverity.unknown.chipLabel, 'Checking…');
      expect(ConnectionSeverity.offline.chipLabel, 'Offline');
      expect(ConnectionSeverity.metered.chipLabel, 'Mobile data');
      expect(ConnectionSeverity.unmetered.chipLabel, 'Wi-Fi');
      expect(ConnectionSeverity.offline.pausesWifiOnlyScan, isTrue);
      expect(ConnectionSeverity.metered.pausesWifiOnlyScan, isTrue);
      expect(ConnectionSeverity.unmetered.pausesWifiOnlyScan, isFalse);
      expect(ConnectionSeverity.unknown.pausesWifiOnlyScan, isFalse);
    });
  });
}
