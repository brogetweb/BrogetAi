/// Safe readers for loosely typed JSON from the backend. A missing or odd value never throws.
String jsonString(Object? v) => v == null ? '' : '$v';
int jsonInt(Object? v) => v is num ? v.round() : int.tryParse('$v') ?? 0;
double jsonDouble(Object? v) => v is num ? v.toDouble() : double.tryParse('$v') ?? 0;
bool jsonBool(Object? v) => v == true;
List<Map<String, dynamic>> jsonList(Object? v) => v is List ? v.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList() : const [];
Map<String, dynamic> jsonMap(Object? v) => v is Map ? Map<String, dynamic>.from(v) : const {};
