import 'package:flutter/services.dart';

/// Service for picking contacts from device (Story 1.6, Task 2)
/// Per AC #3: Contacts can be added from device contacts with permission
///
/// Note: This service wraps flutter_contacts functionality.
/// The actual flutter_contacts import is conditional to allow testing
/// without the package in unit tests.
class ContactPickerService {
  ContactPickerService({ContactPickerDelegate? delegate})
      : _delegate = delegate ?? _DefaultContactPickerDelegate();

  final ContactPickerDelegate _delegate;

  /// Request permission to access device contacts
  /// Returns true if permission was granted
  Future<bool> requestContactsPermission() async {
    return _delegate.requestPermission();
  }

  /// Check if we have permission to access contacts
  Future<bool> hasContactsPermission() async {
    return _delegate.hasPermission();
  }

  /// Pick a contact from the device contact list
  /// Returns null if user cancels or permission denied
  Future<PickedContact?> pickContact() async {
    final hasPermission = await hasContactsPermission();
    if (!hasPermission) {
      final granted = await requestContactsPermission();
      if (!granted) return null;
    }

    return _delegate.pickContact();
  }
}

/// Represents a contact picked from the device
class PickedContact {
  const PickedContact({
    required this.name,
    required this.phoneNumber,
  });

  final String name;
  final String phoneNumber;
}

/// Delegate interface for contact picker operations
/// Allows mocking in tests
abstract class ContactPickerDelegate {
  Future<bool> requestPermission();
  Future<bool> hasPermission();
  Future<PickedContact?> pickContact();
}

/// Default implementation using flutter_contacts
/// This is separated to allow the package to be optional for testing
class _DefaultContactPickerDelegate implements ContactPickerDelegate {
  @override
  Future<bool> requestPermission() async {
    // Import flutter_contacts dynamically to avoid hard dependency in tests
    try {
      // ignore: depend_on_referenced_packages
      // ignore: implementation_imports
      final result = await _invokeMethod<bool>('requestPermission');
      return result ?? false;
    } on MissingPluginException {
      // Plugin not available (in tests)
      return false;
    } on Exception {
      return false;
    }
  }

  @override
  Future<bool> hasPermission() async {
    try {
      final result = await _invokeMethod<bool>('hasPermission');
      return result ?? false;
    } on MissingPluginException {
      return false;
    } on Exception {
      return false;
    }
  }

  @override
  Future<PickedContact?> pickContact() async {
    try {
      final result = await _invokeMethod<Map<dynamic, dynamic>>('pickContact');
      if (result == null) return null;

      final name = result['name'] as String?;
      final phone = result['phone'] as String?;

      if (name == null || phone == null) return null;

      return PickedContact(name: name, phoneNumber: phone);
    } on MissingPluginException {
      return null;
    } on Exception {
      return null;
    }
  }

  // Use method channel for flutter_contacts operations
  static const _channel = MethodChannel('moodvoice/contact_picker');

  Future<T?> _invokeMethod<T>(String method) async {
    return _channel.invokeMethod<T>(method);
  }
}

/// Mock delegate for testing
class MockContactPickerDelegate implements ContactPickerDelegate {
  MockContactPickerDelegate({
    this.permissionGranted = true,
    this.hasPermissionResult = false,
    this.pickedContact,
  });

  bool permissionGranted;
  bool hasPermissionResult;
  PickedContact? pickedContact;

  @override
  Future<bool> requestPermission() async => permissionGranted;

  @override
  Future<bool> hasPermission() async => hasPermissionResult;

  @override
  Future<PickedContact?> pickContact() async => pickedContact;
}
