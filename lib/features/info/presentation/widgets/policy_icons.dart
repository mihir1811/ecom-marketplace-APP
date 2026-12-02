import 'package:flutter/material.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

/// Quiet icon for a marketplace policy id.
IconData policyIconFor(String id) => switch (id) {
  'terms' => PhosphorIconsLight.gavel,
  'privacy' => PhosphorIconsLight.shieldCheck,
  'cookies' => PhosphorIconsLight.cookie,
  'refund-return' => PhosphorIconsLight.arrowCounterClockwise,
  'shipping-delivery' => PhosphorIconsLight.truck,
  'seller' => PhosphorIconsLight.storefront,
  'buyer' => PhosphorIconsLight.handbag,
  'auction' => PhosphorIconsLight.gavel,
  'payment' => PhosphorIconsLight.money,
  'product-listing' => PhosphorIconsLight.diamond,
  'intellectual-property' => PhosphorIconsLight.copyright,
  'contact-dispute' => PhosphorIconsLight.headset,
  _ => PhosphorIconsLight.fileText,
};
