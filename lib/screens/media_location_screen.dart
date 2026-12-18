import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';

class MediaLocationScreen extends StatefulWidget {
  const MediaLocationScreen({super.key});

  @override
  State<MediaLocationScreen> createState() => _MediaLocationScreenState();
}

class _MediaLocationScreenState extends State<MediaLocationScreen> {
  final ImagePicker _imagePicker = ImagePicker();
  Uint8List? _selectedImageBytes;
  Position? _position;
  bool _isLoadingLocation = false;

  Future<bool> _requestCameraPermission() async {
    var status = await Permission.camera.status;
    if (!mounted) return false;
    if (status.isDenied) {
      status = await Permission.camera.request();
    }
    if (!mounted) return false;

    if (status.isGranted) return true;
    if (status.isPermanentlyDenied) {
      await _showAppSettingsDialog(
        title: 'Camera permission is disabled',
        message: 'Allow camera access in app settings to take a photo.',
      );
    } else {
      _showMessage('Camera permission was denied. You can try again.');
    }
    return false;
  }

  Future<void> _takePhoto() async {
    try {
      if (!await _requestCameraPermission()) return;

      // Compress photos to prevent Out-Of-Memory errors on large images.
      final image = await _imagePicker.pickImage(
        source: ImageSource.camera,
        imageQuality: 80,
        maxWidth: 1080,
      );
      if (image == null) return;

      final imageBytes = await image.readAsBytes();
      if (!mounted) return;
      setState(() => _selectedImageBytes = imageBytes);
    } on PlatformException catch (error) {
      _showMessage('Could not open the camera: ${error.message ?? error.code}');
    }
  }

  Future<void> _pickFromGallery() async {
    try {
      // Compress photos to prevent Out-Of-Memory errors on large images.
      final image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
        maxWidth: 1080,
      );
      if (image == null) return;

      final imageBytes = await image.readAsBytes();
      if (!mounted) return;
      setState(() => _selectedImageBytes = imageBytes);
    } on PlatformException catch (error) {
      _showMessage(
        'Could not open the photo library: ${error.message ?? error.code}',
      );
    }
  }

  Future<void> _getCurrentLocation() async {
    setState(() => _isLoadingLocation = true);

    try {
      // A. Check that location services are enabled before checking permission.
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!mounted) return;
      if (!serviceEnabled) {
        await _showLocationSettingsDialog();
        return;
      }

      // B. Check permission and request it only when it has been denied.
      var permission = await Geolocator.checkPermission();
      if (!mounted) return;
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (!mounted) return;

      if (permission == LocationPermission.deniedForever) {
        await _showAppSettingsDialog(
          title: 'Location permission is disabled',
          message:
              'Allow location access in app settings to get your position.',
        );
        return;
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.unableToDetermine) {
        _showMessage('Location permission was denied. You can try again.');
        return;
      }

      // C. Read the device position using high-accuracy location.
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
      if (!mounted) return;
      setState(() => _position = position);
    } on LocationServiceDisabledException {
      await _showLocationSettingsDialog();
    } on PermissionDeniedException {
      _showMessage('Location permission was denied. You can try again.');
    } on PlatformException catch (error) {
      _showMessage(
        'Could not get your location: ${error.message ?? error.code}',
      );
    } catch (error) {
      _showMessage('Could not get your location: $error');
    } finally {
      if (mounted) {
        setState(() => _isLoadingLocation = false);
      }
    }
  }

  Future<void> _showLocationSettingsDialog() async {
    final openSettings = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Location services are off'),
        content: const Text(
          'Turn on location services in system settings to continue.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Open location settings'),
          ),
        ],
      ),
    );

    if (openSettings != true || !mounted) return;
    final opened = await Geolocator.openLocationSettings();
    if (!opened && mounted) {
      _showMessage('Could not open location settings.');
    }
  }

  Future<void> _showAppSettingsDialog({
    required String title,
    required String message,
  }) async {
    final openSettings = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Open app settings'),
          ),
        ],
      ),
    );

    if (openSettings != true || !mounted) return;
    final opened = await openAppSettings();
    if (!opened && mounted) {
      _showMessage('Could not open app settings.');
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Camera and Location')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text('Photo', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 12),
                Container(
                  height: 260,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surfaceContainer,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: _selectedImageBytes == null
                      ? const Icon(Icons.image_outlined, size: 72)
                      : Image.memory(
                          _selectedImageBytes!,
                          width: double.infinity,
                          height: double.infinity,
                          fit: BoxFit.contain,
                        ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(
                      onPressed: _takePhoto,
                      icon: const Icon(Icons.camera_alt_outlined),
                      label: const Text('Take photo'),
                    ),
                    OutlinedButton.icon(
                      onPressed: _pickFromGallery,
                      icon: const Icon(Icons.photo_library_outlined),
                      label: const Text('Choose from gallery'),
                    ),
                  ],
                ),
                const SizedBox(height: 32),
                Text('Location', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerLeft,
                  child: FilledButton.icon(
                    onPressed: _isLoadingLocation ? null : _getCurrentLocation,
                    icon: _isLoadingLocation
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.my_location),
                    label: Text(
                      _isLoadingLocation
                          ? 'Getting location...'
                          : 'Get current location',
                    ),
                  ),
                ),
                if (_position case final position?) ...[
                  const SizedBox(height: 16),
                  Card(
                    child: Column(
                      children: [
                        _PositionRow(
                          label: 'Latitude',
                          value: position.latitude,
                        ),
                        _PositionRow(
                          label: 'Longitude',
                          value: position.longitude,
                        ),
                        _PositionRow(
                          label: 'Accuracy',
                          value: position.accuracy,
                          suffix: ' m',
                        ),
                        _PositionRow(
                          label: 'Altitude',
                          value: position.altitude,
                          suffix: ' m',
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PositionRow extends StatelessWidget {
  const _PositionRow({
    required this.label,
    required this.value,
    this.suffix = '',
  });

  final String label;
  final double value;
  final String suffix;

  @override
  Widget build(BuildContext context) => ListTile(
    title: Text(label),
    trailing: Text('${value.toStringAsFixed(6)}$suffix'),
  );
}
