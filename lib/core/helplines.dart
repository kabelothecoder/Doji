import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A free line to talk to someone now.
typedef Helpline = ({String name, String number, String hours});

const kSadag = (name: 'SADAG', number: '0800 567 567', hours: 'free, 24/7');

/// Lines by ISO country code. ZA = SADAG. Others are each country's national
/// crisis or suicide-prevention line.
// TODO(backend): a reviewed, remotely updated list (numbers change).
const _byRegion = <String, List<Helpline>>{
  'ZA': [kSadag],
  'US': [(name: '988 lifeline', number: '988', hours: 'free, 24/7')],
  'CA': [(name: '988 lifeline', number: '988', hours: 'free, 24/7')],
  'GB': [(name: 'samaritans', number: '116 123', hours: 'free, 24/7')],
  'IE': [(name: 'samaritans', number: '116 123', hours: 'free, 24/7')],
  'AU': [(name: 'lifeline', number: '13 11 14', hours: '24/7')],
  'NZ': [(name: 'need to talk', number: '1737', hours: 'free, 24/7')],
  'IN': [(name: 'tele-manas', number: '14416', hours: 'free, 24/7')],
  'DE': [(name: 'telefonseelsorge', number: '0800 111 0 111', hours: 'free, 24/7')],
  'FR': [(name: '3114', number: '3114', hours: 'free, 24/7')],
};

/// No list for the region: the emergency number most phones accept, and SADAG
/// (doji's home line).
const _fallback = <Helpline>[(name: 'emergency', number: '112', hours: 'any phone'), kSadag];

/// The device's country (from its locale), upper case, or null.
final helplineRegionProvider = Provider<String?>(
  (ref) => PlatformDispatcher.instance.locale.countryCode?.toUpperCase(),
);

/// The lines to show for the device's region, the first one leading.
final helplinesProvider = Provider<List<Helpline>>(
  (ref) => _byRegion[ref.watch(helplineRegionProvider)] ?? _fallback,
);
