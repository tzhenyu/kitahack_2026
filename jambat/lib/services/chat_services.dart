import 'package:cloud_functions/cloud_functions.dart';

class ChatService {
  final FirebaseFunctions _functions = FirebaseFunctions.instance;

  Future<String> sendMessage(String message) async {
    try {
      final callable = _functions.httpsCallable('chat');
      final result = await callable.call(<String, dynamic>{
        'message': message,
      });
      return result.data as String;
    } catch (e) {
      print('Error calling chat function: $e');
      return 'Sorry, I am having trouble connecting. Please try again later.';
    }
  }
}
