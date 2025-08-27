import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fitfusion/screens/member/Chat%20with%20your%20AI%20fitness%20Trainer/model/chat_model.dart';
import 'package:fitfusion/screens/member/Workout%20Plan%20Feature/services/gemini_service.dart';

class FitnessTrainerChatService {
  final GeminiService _geminiService = GeminiService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Future<void> sendMessage(String message) async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) throw Exception('User not logged in');

    final userMessage = ChatMessage(
      message: message,
      sender: 'User',
      timestamp: DateTime.now(),
    );

    // Save user message to Firestore
    await _firestore
        .collection('chat_histories')
        .doc(userId)
        .collection('messages')
        .add(userMessage.toMap());

    // Get AI response
    final aiResponse = await _geminiService.getFitnessTrainerResponse(
      message,
      userId,
    );

    // Save AI response to Firestore
    await _firestore
        .collection('chat_histories')
        .doc(userId)
        .collection('messages')
        .add(aiResponse.toMap());
  }

  Stream<List<ChatMessage>> getMessages() {
    final userId = _auth.currentUser?.uid;
    if (userId == null) return Stream.value([]);

    return _firestore
        .collection('chat_histories')
        .doc(userId)
        .collection('messages')
        .orderBy('timestamp', descending: false)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs
                  .map((doc) => ChatMessage.fromMap(doc.data()))
                  .toList(),
        );
  }
}
