import 'dart:async'; 
import 'package:flutter/material.dart'; 
import 'package:flutter_blue_plus/flutter_blue_plus.dart'; 
import 'package:permission_handler/permission_handler.dart'; 
 
void main() { 
  runApp(const MyApp()); 
} 
 
class MyApp extends StatelessWidget { 
  const MyApp({super.key}); 
 
  @override 
  Widget build(BuildContext context) { 
    return const MaterialApp( 
      home: BLELabDemo(), 
      debugShowCheckedModeBanner: false, 
    ); 
  } 
} 
 
class BLELabDemo extends StatefulWidget { 
  const BLELabDemo({super.key}); 
 
  @override 
  State<BLELabDemo> createState() => _BLELabDemoState(); 
} 
 
class _BLELabDemoState extends State<BLELabDemo> { 
  List<ScanResult> _results = []; 
  StreamSubscription<List<ScanResult>>? _scanSubscription; 
  bool _isScanning = false; 
  String _statusMessage = 'Tap Start Scan to discover nearby BLE devices'; 
 
  @override 
  void initState() { 
    super.initState(); 
    _scanSubscription = FlutterBluePlus.scanResults.listen((results) { 
      if (!mounted) return; 
      setState(() { 
        _results = results; 
      }); 
    }); 
  } 
 
  @override 
  void dispose() { 
    _scanSubscription?.cancel(); 
    FlutterBluePlus.stopScan(); 
    super.dispose(); 
  } 
 
  Future<void> startScan() async { 
    final scanPermission = await Permission.bluetoothScan.request(); 
    if (!scanPermission.isGranted) { 
      if (!mounted) return; 
      setState(() { 
        _statusMessage = 'Bluetooth scan permission was denied'; 
      }); 
      return; 
    } 
 
    final connectPermission = await Permission.bluetoothConnect.request(); 
    if (!connectPermission.isGranted) { 
      if (!mounted) return; 
      setState(() { 
        _statusMessage = 'Bluetooth connect permission was denied'; 
      }); 
      return; 
    } 
 
    final locationPermission = await Permission.locationWhenInUse.request(); 
    if (!locationPermission.isGranted) { 
      if (!mounted) return; 
      setState(() { 
        _statusMessage = 'Location permission is required for BLE scanning'; 
      }); 
      return; 
    } 
 
    await FlutterBluePlus.stopScan(); 
 
    if (!mounted) return; 
    setState(() { 
      _isScanning = true; 
      _results = []; 
      _statusMessage = 'Scanning for nearby devices...'; 
    }); 
 
    try { 
      await FlutterBluePlus.startScan(timeout: const Duration(seconds: 10)); 
    } catch (e) { 
      if (!mounted) return; 
      setState(() { 
        _statusMessage = 'Scan failed: $e'; 
      }); 
    } finally { 
      if (mounted) { 
        setState(() { 
          _isScanning = false; 
        }); 
      } 
    } 
  } 
 
  Future<void> stopScan() async { 
    await FlutterBluePlus.stopScan(); 
    if (!mounted) return; 
    setState(() { 
      _isScanning = false; 
      _statusMessage = 'Scan stopped'; 
    }); 
  } 
 
  @override 
  Widget build(BuildContext context) { 
    return Scaffold( 
      appBar: AppBar(title: const Text('BLE Device(s) Detection')), 
      body: Column( 
        children: [ 
          Padding( 
            padding: const EdgeInsets.all(12), 
            child: Text( 
              _statusMessage, 
              textAlign: TextAlign.center, 
            ), 
          ), 
          Row( 
            mainAxisAlignment: MainAxisAlignment.spaceEvenly, 
            children: [ 
              ElevatedButton( 
                onPressed: _isScanning ? null : startScan, 
                child: const Text('Start Scan'), 
              ), 
              ElevatedButton( 
                onPressed: _isScanning ? stopScan : null, 
                child: const Text('Stop Scan'), 
              ), 
            ], 
          ), 
          Expanded(
            child: ListView.builder(
              itemCount: _results.length,
              itemBuilder: (context, index) {
                final sortedResults = [..._results]
                  ..sort((a, b) => b.rssi.compareTo(a.rssi));

                final result = sortedResults[index];
                final device = result.device;

                return Card(
                  margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  child: ListTile(
                    leading: const Icon(Icons.bluetooth),
                    title: Text(
                      device.platformName.isEmpty
                        ? 'Unknown Device'
                        : device.platformName,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      'ID: ${device.remoteId.str}\nRSSI: ${result.rssi} dBm',
                    ),
                    trailing: Text(
                      result.rssi > -50
                        ? 'Strong'
                        : result.rssi > -70
                          ? 'Medium'
                          : 'Weak',
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
