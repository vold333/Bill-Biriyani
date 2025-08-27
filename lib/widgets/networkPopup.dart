// snackbar_util.dart
import 'package:flutter/material.dart';
import 'package:awesome_snackbar_content/awesome_snackbar_content.dart';

OverlayEntry? _overlayEntry;

void showAwesomeSnackBar({
  required BuildContext context,
  required String title,
  required String message,
  required ContentType contentType,
}) {
  // Avoid adding multiple snackbars
  if (_overlayEntry != null) return;

  final overlay = Overlay.of(context);
  _overlayEntry = OverlayEntry(
    builder: (context) => Positioned(
      top: MediaQuery.of(context).padding.top + 15,
      left: 10,
      right: 10,
      child: Material(
        color: Colors.transparent,
        child: AwesomeSnackbarContent(
          title: title,
          message: message,
          contentType: contentType,
          inMaterialBanner: true,
        ),
      ),
    ),
  );

  overlay.insert(_overlayEntry!);
}

void removeSnackBar() {
  _overlayEntry?.remove();
  _overlayEntry = null;
}
