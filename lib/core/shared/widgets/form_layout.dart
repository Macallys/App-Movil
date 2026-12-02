import 'package:flutter/material.dart';

import '../../theme/app_spacing.dart';

EdgeInsets formScrollPadding(BuildContext context) {
  final keyboard = MediaQuery.viewInsetsOf(context).bottom;
  return EdgeInsets.fromLTRB(
    AppSpacing.lg,
    AppSpacing.lg,
    AppSpacing.lg,
    AppSpacing.lg + keyboard,
  );
}

void revealFirstFormError(GlobalKey<FormState> formKey) {
  final context = formKey.currentContext;
  if (context == null) {
    return;
  }
  var found = false;
  void visit(Element element) {
    if (found) {
      return;
    }
    if (element is StatefulElement &&
        element.state is FormFieldState<dynamic>) {
      final field = element.state as FormFieldState<dynamic>;
      if (field.hasError) {
        found = true;
        Scrollable.ensureVisible(
          element,
          alignment: 0.15,
          duration: const Duration(milliseconds: 200),
        );
        return;
      }
    }
    element.visitChildren(visit);
  }

  context.visitChildElements(visit);
}
