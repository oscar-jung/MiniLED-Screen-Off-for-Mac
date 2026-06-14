import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:tray_manager/tray_manager.dart';
import 'package:window_manager/window_manager.dart';

const _blackoutChannel = MethodChannel('screen_off/blackout');

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await windowManager.ensureInitialized();
  await windowManager.hide();

  runApp(const ScreenOffApp());
}

class ScreenOffApp extends StatefulWidget {
  const ScreenOffApp({super.key});
  @override
  State<ScreenOffApp> createState() => _ScreenOffAppState();
}

class _ScreenOffAppState extends State<ScreenOffApp> with TrayListener {
  bool _isScreenOff = false;

  @override
  void initState() {
    super.initState();
    _initSystemTray();
    _blackoutChannel.setMethodCallHandler((call) async {
      if (call.method == 'didExitBlackout' && mounted) {
        setState(() => _isScreenOff = false);
        await _updateContextMenu();
      }
    });
  }

  @override
  void dispose() {
    trayManager.removeListener(this);
    super.dispose();
  }

  Future<void> _initSystemTray() async {
    trayManager.addListener(this);
    await trayManager.setIcon('assets/images/tray_icon.png', isTemplate: true);
    await _updateContextMenu();
  }

  Future<void> _updateContextMenu() async {
    List<MenuItem> items = [
      MenuItem(
        key: 'toggle_screen',
        label: _isScreenOff ? 'Turn on screen' : 'Turn off screen',
      ),
      MenuItem.separator(),
      MenuItem(key: 'action_quit', label: 'Quit Application'),
    ];

    await trayManager.setContextMenu(Menu(items: items));
  }

  @override
  void onTrayMenuItemClick(MenuItem menuItem) async {
    if (menuItem.key == 'toggle_screen') {
      if (_isScreenOff) {
        await _blackoutChannel.invokeMethod('off');
      } else {
        await _blackoutChannel.invokeMethod('on');
      }

      // Flip state and update menu item text
      setState(() {
        _isScreenOff = !_isScreenOff;
      });
      await _updateContextMenu();
    } else if (menuItem.key == 'action_quit') {
      windowManager.destroy();
    }
  }

  @override
  void onTrayIconMouseDown() {
    trayManager.popUpContextMenu();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: _isScreenOff ? Colors.black : Colors.transparent,
        body: const SizedBox.expand(),
      ),
    );
  }
}
