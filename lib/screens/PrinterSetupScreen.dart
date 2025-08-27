import 'package:flutter/material.dart';
import 'package:blue_thermal_printer/blue_thermal_printer.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PrinterSetupScreen extends StatefulWidget {
  @override
  _PrinterSetupScreenState createState() => _PrinterSetupScreenState();
}

class _PrinterSetupScreenState extends State<PrinterSetupScreen> {
  final BlueThermalPrinter _printer = BlueThermalPrinter.instance;
  List<BluetoothDevice> _devices = [];
  BluetoothDevice? _selectedDevice;
  BluetoothDevice? _lastConnectedDevice;
  bool _isLoading = false;
  String _status = "No printer connected";

  @override
  void initState() {
    super.initState();
    _loadLastConnectedDevice();
    _getPairedDevices();
  }

  Future<void> _loadLastConnectedDevice() async {
    final prefs = await SharedPreferences.getInstance();
    final name = prefs.getString('last_printer_name');
    final address = prefs.getString('last_printer_address');

    if (name != null && address != null) {
      setState(() {
        _lastConnectedDevice = BluetoothDevice(name, address);
      });
    }
  }

  Future<void> _saveLastConnectedDevice(BluetoothDevice device) async {
    final prefs = await SharedPreferences.getInstance();
    prefs.setString('last_printer_name', device.name ?? "");
    prefs.setString('last_printer_address', device.address ?? "");
  }

  Future<void> _getPairedDevices() async {
    setState(() {
      _isLoading = true;
    });

    try {
      List<BluetoothDevice> devices = await _printer.getBondedDevices();
      setState(() {
        _devices = devices;
        _isLoading = false;
      });

      if (_lastConnectedDevice != null) {
        _connectToDevice(_lastConnectedDevice!);
      }
    } catch (e) {
      setState(() {
        _status = "Failed to get paired devices: $e";
        _isLoading = false;
      });
    }
  }

  Future<void> _connectToDevice(BluetoothDevice device) async {
    try {
      await _printer.connect(device);
      setState(() {
        _selectedDevice = device;
        _status = "Connected to ${device.name}";
      });
      _saveLastConnectedDevice(device);
    } catch (e) {
      showDialog(
        context: context,
        builder: (context) {
          return AlertDialog(
            title: Text("Connection Failed"),
            content: Text("Failed to connect: $e"),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text("OK"),
              ),
            ],
          );
        },
      );
    }
  }

  Future<void> _disconnectPrinter() async {
    await _printer.disconnect();
    setState(() {
      _selectedDevice = null;
      _status = "Printer disconnected";
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Printer Setup")),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  _selectedDevice != null ? Icons.check_circle : Icons.error,
                  color: _selectedDevice != null ? Colors.green : Colors.red,
                ),
                SizedBox(width: 8),
                Text(
                  _status,
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            SizedBox(height: 20),
            Expanded(
              child: _isLoading
                  ? Center(child: CircularProgressIndicator())
                  : _devices.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text("No paired devices found."),
                              SizedBox(height: 10),
                              ElevatedButton(
                                onPressed: _getPairedDevices,
                                child: Text("Retry"),
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          itemCount: _devices.length,
                          itemBuilder: (context, index) {
                            final device = _devices[index];
                            return Card(
                              elevation: 2,
                              child: ListTile(
                                leading: Icon(Icons.print, color: Colors.blue),
                                title: Text(device.name ?? "Unknown Device"),
                                subtitle: Text(device.address ?? "Unknown Address"),
                                trailing: ElevatedButton(
                                  onPressed: () => _connectToDevice(device),
                                  child: Text("Connect"),
                                ),
                              ),
                            );
                          },
                        ),
            ),
            if (_selectedDevice != null)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _disconnectPrinter,
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                  child: Text("Disconnect from ${_selectedDevice!.name}",style: TextStyle(color: Colors.white),),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
