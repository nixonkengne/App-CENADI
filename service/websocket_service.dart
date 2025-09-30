import 'package:socket_io_client/socket_io_client.dart' as IO;

class WebSocketService {
  static IO.Socket? _socket;
  static Function(Map<String, dynamic>)? onAttendanceChanged;
  static Function(Map<String, dynamic>)? onEmployeeCreated;
  static Function(Map<String, dynamic>)? onEmployeeDeleted;

  static void connect(String userType) {
    _socket = IO.io('http://192.168.43.221:8000', <String, dynamic>{
      'transports': ['websocket'],
      'autoConnect': true,
    });

    _socket!.onConnect((_) {
      print('WebSocket connecté');
      // Enregistrer le type d'utilisateur
      _socket!.emit('register', {'type': userType});
    });

    _socket!.on('registered', (data) {
      print('Enregistré comme: $userType');
    });

    _socket!.on('attendance_changed', (data) {
      print('Pointage modifié: $data');
      if (onAttendanceChanged != null) {
        onAttendanceChanged!(Map<String, dynamic>.from(data));
      }
    });

    _socket!.on('employee_created', (data) {
      print('Employé créé: $data');
      if (onEmployeeCreated != null) {
        onEmployeeCreated!(Map<String, dynamic>.from(data));
      }
    });

    _socket!.on('employee_deleted', (data) {
      print('Employé supprimé: $data');
      if (onEmployeeDeleted != null) {
        onEmployeeDeleted!(Map<String, dynamic>.from(data));
      }
    });

    _socket!.onDisconnect((_) => print('WebSocket déconnecté'));
  }

  static void disconnect() {
    _socket?.disconnect();
    _socket?.dispose();
  }

  static void emit(String event, Map<String, dynamic> data) {
    _socket?.emit(event, data);
  }
}