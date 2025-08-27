import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:math';
import '../../utils/responsive_utils.dart';
import '../../common_widget/responsive_wrapper.dart';

class TokenGeneratorScreen extends StatefulWidget {
  final String gymId;
  
  const TokenGeneratorScreen({Key? key, required this.gymId}) : super(key: key);

  @override
  _TokenGeneratorScreenState createState() => _TokenGeneratorScreenState();
}

class _TokenGeneratorScreenState extends State<TokenGeneratorScreen> {
  final _formKey = GlobalKey<FormState>();
  int _tokenCount = 1;
  String _selectedPlan = 'basic'; // Default to basic plan
  bool _isGenerating = false;
  List<String> _generatedTokens = [];
  
  // Controller for accessing generated tokens
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  // Generate a unique token
  String _generateUniqueToken() {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final random = Random.secure();
    final prefix = widget.gymId.substring(0, min(4, widget.gymId.length)).toUpperCase();
    
    // Generate 8 random characters
    final randomChars = List.generate(8, (index) => chars[random.nextInt(chars.length)]).join();
    
    // Combine with the gym prefix to create a 12-character token
    return '$prefix-$randomChars';
  }

  // Store tokens in Firestore
  Future<void> _storeTokens(List<String> tokens) async {
    final batch = FirebaseFirestore.instance.batch();
    final tokenCollection = FirebaseFirestore.instance.collection('subscription_tokens');
    
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return;
    
    final timestamp = Timestamp.now();
    
    for (String token in tokens) {
      final tokenDoc = tokenCollection.doc(token);
      batch.set(tokenDoc, {
        'token': token,
        'gym_id': widget.gymId,
        'plan_type': _selectedPlan,
        'is_used': false,
        'created_by': currentUser.uid,
        'created_at': timestamp,
        'used_by': null,
        'used_at': null,
      });
    }
    
    await batch.commit();
  }

  // Generate tokens
  Future<void> _generateTokens() async {
    if (!_formKey.currentState!.validate()) return;
    
    setState(() {
      _isGenerating = true;
      _generatedTokens = [];
    });
    
    try {
      // Generate unique tokens
      final tokens = List.generate(_tokenCount, (_) => _generateUniqueToken());
      
      // Store in Firestore
      await _storeTokens(tokens);
      
      setState(() {
        _generatedTokens = tokens;
        _isGenerating = false;
      });
      
      // Scroll to the tokens section
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollController.hasClients) {
          _scrollController.animateTo(
            _scrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
        }
      });
    } catch (e) {
      setState(() {
        _isGenerating = false;
      });
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error generating tokens: $e')),
      );
    }
  }

  // Copy token to clipboard
  void _copyToClipboard(String text) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Copied to clipboard')),
    );
  }
  
  // Copy all tokens to clipboard
  void _copyAllToClipboard() {
    final allTokens = _generatedTokens.join('\n');
    Clipboard.setData(ClipboardData(text: allTokens));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('All tokens copied to clipboard')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Generate Subscription Tokens'),
      ),
      body: SingleChildScrollView(
        controller: _scrollController,
        padding: context.rPadding(horizontal: 16, vertical: 16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ResponsiveText(
                'Generate tokens for members who pay locally',
                style: TextStyle(fontSize: context.rFontSize(16)),
              ),
              context.vSpace(24),
              
              // Membership plan selection
              ResponsiveText(
                'Select Membership Plan',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              context.vSpace(8),
              DropdownButtonFormField<String>(
                value: _selectedPlan,
                decoration: InputDecoration(
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(context.rRadius(8)),
                  ),
                  contentPadding: context.rPadding(horizontal: 12, vertical: 8),
                ),
                items: const [
                  DropdownMenuItem(
                    value: 'basic',
                    child: Text('Basic Plan'),
                  ),
                  DropdownMenuItem(
                    value: 'premium',
                    child: Text('Premium Plan'),
                  ),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      _selectedPlan = value;
                    });
                  }
                },
              ),
              const SizedBox(height: 16),
              
              // Number of tokens to generate
              ResponsiveText(
                'Number of Tokens to Generate',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              context.vSpace(8),
              TextFormField(
                initialValue: _tokenCount.toString(),
                decoration: InputDecoration(
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(context.rRadius(8)),
                  ),
                  hintText: 'Enter number of tokens',
                ),
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter a number';
                  }
                  final count = int.tryParse(value);
                  if (count == null || count < 1 || count > 50) {
                    return 'Please enter a number between 1 and 50';
                  }
                  return null;
                },
                onChanged: (value) {
                  final count = int.tryParse(value);
                  if (count != null && count > 0) {
                    setState(() {
                      _tokenCount = count;
                    });
                  }
                },
              ),
              context.vSpace(24),
              
              // Generate button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isGenerating ? null : _generateTokens,
                  style: ElevatedButton.styleFrom(
                    padding: context.rPadding(vertical: 12),
                  ),
                  child: _isGenerating
                      ? const CircularProgressIndicator()
                      : const Text('GENERATE TOKENS'),
                ),
              ),
              
              // Generated tokens section
              if (_generatedTokens.isNotEmpty) ...[
                context.vSpace(32),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    ResponsiveText(
                      'Generated Tokens',
                      style: TextStyle(
                        fontSize: context.rFontSize(18),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    TextButton.icon(
                      icon: const Icon(Icons.copy_all),
                      label: const Text('Copy All'),
                      onPressed: _copyAllToClipboard,
                    ),
                  ],
                ),
                context.vSpace(8),
                ResponsiveText(
                  'Share these tokens with members who have paid locally. Each token can only be used once.',
                  style: TextStyle(fontStyle: FontStyle.italic),
                ),
                context.vSpace(16),
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _generatedTokens.length,
                  itemBuilder: (context, index) {
                    final token = _generatedTokens[index];
                    return Card(
                      margin: EdgeInsets.only(bottom: context.rHeight(8)),
                      child: ListTile(
                        title: Text(
                          token,
                          style: TextStyle(fontFamily: 'monospace', fontSize: context.rFontSize(14)),
                        ),
                        subtitle: Text(
                          'Plan: ${_selectedPlan.toUpperCase()}',
                          style: TextStyle(
                            color: _selectedPlan == 'basic'
                                ? Colors.blue[700]
                                : Colors.purple[700],
                          ),
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.copy),
                          onPressed: () => _copyToClipboard(token),
                          tooltip: 'Copy token',
                        ),
                      ),
                    );
                  },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
