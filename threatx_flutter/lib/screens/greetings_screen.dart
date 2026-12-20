import 'dart:convert';
import 'package:flutter/material.dart';
import '../client.dart';

class GreetingsScreen extends StatefulWidget {
  final Future<void> Function()? onSignOut;

  const GreetingsScreen({super.key, this.onSignOut});

  @override
  State<GreetingsScreen> createState() => _GreetingsScreenState();
}

class _GreetingsScreenState extends State<GreetingsScreen> {
  final TextEditingController _textController = TextEditingController();
  final TextEditingController _urlController = TextEditingController();

  Map<String, dynamic>? _result;
  Map<String, dynamic>? _urlResult;

  String? _error;
  String? _urlMessage;

  bool _isLoading = false;
  bool _isUrlLoading = false;
  bool bool_isUrlValid = false;

  Future<void> _analyzeMessage() async {
    final message = _textController.text.trim();

    if (message.isEmpty) {
      setState(() {
        _error = 'Please enter a message to analyze.';
        _result = null;
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
      _result = null;
    });

    try {
      final response = await client.threatx.analyzeMessage(message);
      final decoded = jsonDecode(response);

      if (decoded is! Map<String, dynamic>) {
        throw Exception('Invalid backend response');
      }

      if (!mounted) return;

      setState(() {
        _result = decoded;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = 'Unable to analyze message. Check backend connection.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _analyzeUrl() async {
    final input = _urlController.text.trim();
    final uri = Uri.tryParse(input);

    final valid = uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty &&
        uri.host.contains('.') &&
        !uri.host.startsWith('.') &&
        !uri.host.endsWith('.') &&
        !uri.host.contains(' ');

    if (!valid) {
      setState(() {
        bool_isUrlValid = false;
        _urlMessage =
            'Invalid URL. Enter a URL starting with http:// or https://';
        _urlResult = null;
      });
      return;
    }

    setState(() {
      bool_isUrlValid = true;
      _isUrlLoading = true;
      _urlMessage = 'Submitting URL for VirusTotal security analysis...';
      _urlResult = null;
    });

    try {
      final response = await client.threatx.analyzeUrl(input);
      final decoded = jsonDecode(response);

      if (decoded is! Map<String, dynamic>) {
        throw Exception('Invalid backend response');
      }

      if (!mounted) return;

      setState(() {
        _urlResult = decoded;
        _urlMessage =
            '${decoded['verdict'] ?? 'SCAN COMPLETE'}';
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _urlMessage =
            'Unable to scan URL. Check backend connection and VirusTotal API configuration.';
        _urlResult = null;
      });
    } finally {
      if (mounted) {
        setState(() {
          _isUrlLoading = false;
        });
      }
    }
  }

  Color _riskColor(int score) {
    if (score >= 70) {
      return const Color(0xFFFF4757);
    } else if (score >= 30) {
      return const Color(0xFFFFB020);
    }
    return const Color(0xFF00E5A0);
  }

  @override
  void dispose() {
    _textController.dispose();
    _urlController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final riskScore = _result?['riskScore'] ?? 0;
    final score = riskScore is int ? riskScore : 0;
    final riskColor = _riskColor(score);

    final urlRiskScore = _urlResult?['riskScore'] ?? 0;
    final urlScore = urlRiskScore is int ? urlRiskScore : 0;
    final urlRiskColor = _riskColor(urlScore);

    return Scaffold(
      backgroundColor: const Color(0xFF080D19),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            // HEADER
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF00D9FF).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.shield_outlined,
                    color: Color(0xFF00D9FF),
                    size: 30,
                  ),
                ),
                const SizedBox(width: 12),
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'ThreatX',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      'DIGITAL THREAT INTELLIGENCE',
                      style: TextStyle(
                        color: Color(0xFF00D9FF),
                        fontSize: 10,
                        letterSpacing: 1.4,
                      ),
                    ),
                  ],
                ),
              ],
            ),

            const SizedBox(height: 32),

            const Text(
              'Stay one step ahead.',
              style: TextStyle(
                color: Colors.white,
                fontSize: 28,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 8),

            const Text(
              'Analyze suspicious messages and uncover potential scams before they catch you.',
              style: TextStyle(
                color: Color(0xFF9BA8C1),
                fontSize: 15,
                height: 1.5,
              ),
            ),

            const SizedBox(height: 28),

            // MESSAGE ANALYZER
            _buildScannerCard(
              title: 'MESSAGE ANALYZER',
              icon: Icons.message_outlined,
              child: Column(
                children: [
                  TextField(
                    controller: _textController,
                    maxLines: 5,
                    style: const TextStyle(color: Colors.white),
                    decoration: _inputDecoration(
                      'Paste a suspicious message here...',
                    ),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton.icon(
                      onPressed: _isLoading ? null : _analyzeMessage,
                      icon: Icon(
                        _isLoading ? Icons.hourglass_top : Icons.security,
                      ),
                      label: Text(
                        _isLoading
                            ? 'ANALYZING THREAT...'
                            : 'ANALYZE MESSAGE',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1,
                        ),
                      ),
                      style: _buttonStyle(),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // URL SCANNER
            _buildScannerCard(
              title: 'URL SECURITY SCANNER',
              icon: Icons.link,
              child: Column(
                children: [
                  TextField(
                    controller: _urlController,
                    keyboardType: TextInputType.url,
                    style: const TextStyle(color: Colors.white),
                    decoration: _inputDecoration(
                      'https://example.com',
                    ),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton.icon(
                      onPressed: _isUrlLoading ? null : _analyzeUrl,
                      icon: Icon(
                        _isUrlLoading
                            ? Icons.hourglass_top
                            : Icons.travel_explore,
                      ),
                      label: Text(
                        _isUrlLoading
                            ? 'SCANNING URL...'
                            : 'SCAN URL',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1,
                        ),
                      ),
                      style: _buttonStyle(),
                    ),
                  ),

                  if (_isUrlLoading) ...[
                    const SizedBox(height: 18),
                    const LinearProgressIndicator(
                      color: Color(0xFF00D9FF),
                      backgroundColor: Color(0xFF24334B),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Checking threat intelligence...',
                      style: TextStyle(color: Color(0xFF9BA8C1)),
                    ),
                  ],

                  if (_urlMessage != null) ...[
                    const SizedBox(height: 16),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: _urlResult != null
                            ? const Color(0xFF123126)
                            : const Color(0xFF351820),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        _urlMessage!,
                        style: TextStyle(
                          color: _urlResult != null
                              ? const Color(0xFF00E5A0)
                              : const Color(0xFFFF6475),
                        ),
                      ),
                    ),
                  ],

                  // URL RESULT
                  if (_urlResult != null) ...[
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: const Color(0xFF080D19),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: urlRiskColor),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'VIRUSTOTAL SCAN RESULT',
                            style: TextStyle(
                              color: Color(0xFF9BA8C1),
                              letterSpacing: 1.1,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${_urlResult!['verdict'] ?? 'UNKNOWN'}',
                                  style: TextStyle(
                                    color: urlRiskColor,
                                    fontSize: 21,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              Text(
                                '$urlScore/100',
                                style: TextStyle(
                                  color: urlRiskColor,
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: LinearProgressIndicator(
                              value: urlScore.clamp(0, 100) / 100,
                              minHeight: 10,
                              backgroundColor: const Color(0xFF24334B),
                              color: urlRiskColor,
                            ),
                          ),
                          const SizedBox(height: 20),
                          _buildUrlStat(
                            'Malicious detections',
                            _urlResult!['malicious'] ?? 0,
                            const Color(0xFFFF4757),
                          ),
                          _buildUrlStat(
                            'Suspicious detections',
                            _urlResult!['suspicious'] ?? 0,
                            const Color(0xFFFFB020),
                          ),
                          _buildUrlStat(
                            'Harmless detections',
                            _urlResult!['harmless'] ?? 0,
                            const Color(0xFF00E5A0),
                          ),
                          _buildUrlStat(
                            'Undetected',
                            _urlResult!['undetected'] ?? 0,
                            const Color(0xFF9BA8C1),
                          ),
                          const SizedBox(height: 18),
                          const Text(
                            'Safety Recommendation',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            '${_urlResult!['recommendation'] ?? 'Stay cautious.'}',
                            style: const TextStyle(
                              color: Color(0xFFCFD8E8),
                              height: 1.5,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            '${_urlResult!['disclaimer'] ?? 'A clean scan does not guarantee a URL is safe.'}',
                            style: const TextStyle(
                              color: Color(0xFF65738B),
                              fontSize: 12,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 24),

            if (_isLoading)
              const Center(
                child: CircularProgressIndicator(
                  color: Color(0xFF00D9FF),
                ),
              ),

            if (_error != null)
              _buildStatusCard(
                message: _error!,
                color: const Color(0xFFFF6475),
                icon: Icons.error_outline,
              ),

            // MESSAGE RESULT
            if (_result != null) ...[
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: const Color(0xFF111A2B),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: riskColor),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'THREAT ANALYSIS RESULT',
                      style: TextStyle(
                        color: Color(0xFF9BA8C1),
                        letterSpacing: 1.2,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${_result!['verdict'] ?? 'UNKNOWN'}',
                            style: TextStyle(
                              color: riskColor,
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        Text(
                          '$score/100',
                          style: TextStyle(
                            color: riskColor,
                            fontSize: 26,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: LinearProgressIndicator(
                        value: score.clamp(0, 100) / 100,
                        minHeight: 10,
                        backgroundColor: const Color(0xFF24334B),
                        color: riskColor,
                      ),
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      'Suspicious Indicators',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ...((_result!['reasons'] as List?) ?? []).map(
                      (reason) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.warning_amber_rounded,
                              color: riskColor,
                              size: 20,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                '$reason',
                                style: const TextStyle(
                                  color: Color(0xFFCFD8E8),
                                  height: 1.4,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'Safety Recommendation',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      '${_result!['recommendation'] ?? 'Stay cautious.'}',
                      style: const TextStyle(
                        color: Color(0xFFCFD8E8),
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 24),

            const Center(
              child: Text(
                'THREATX  •  YOUR DIGITAL SAFETY PARTNER',
                style: TextStyle(
                  color: Color(0xFF53627B),
                  fontSize: 11,
                  letterSpacing: 1,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUrlStat(String label, dynamic value, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(color: Color(0xFFCFD8E8)),
            ),
          ),
          Text(
            '$value',
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScannerCard({
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF111A2B),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFF24334B),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                icon,
                color: const Color(0xFF00D9FF),
              ),
              const SizedBox(width: 10),
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          child,
        ],
      ),
    );
  }

  Widget _buildStatusCard({
    required String message,
    required Color color,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF351820),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(icon, color: color),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: TextStyle(color: color),
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(
        color: Color(0xFF65738B),
      ),
      filled: true,
      fillColor: const Color(0xFF080D19),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(
          color: Color(0xFF24334B),
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(
          color: Color(0xFF24334B),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(
          color: Color(0xFF00D9FF),
        ),
      ),
    );
  }

  ButtonStyle _buttonStyle() {
    return ElevatedButton.styleFrom(
      backgroundColor: const Color(0xFF00D9FF),
      foregroundColor: const Color(0xFF080D19),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
      ),
    );
  }
}