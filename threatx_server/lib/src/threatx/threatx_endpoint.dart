import 'dart:convert';
import 'dart:io';

import 'package:serverpod/serverpod.dart';
import 'package:http/http.dart' as http;

class ThreatxEndpoint extends Endpoint {
  // =========================================================
  // MESSAGE ANALYZER
  // =========================================================

  Future<String> analyzeMessage(
    Session session,
    String message,
  ) async {
    final text = message.trim().toLowerCase();

    if (text.isEmpty) {
      return jsonEncode({
        'riskScore': 0,
        'verdict': 'INVALID INPUT',
        'reasons': ['Message cannot be empty.'],
        'recommendation': 'Enter a message to analyze.',
      });
    }

    int riskScore = 0;
    final reasons = <String>[];

    final urgencyWords = [
      'urgent',
      'immediately',
      'act now',
      'limited time',
      'within 24 hours',
      'expires today',
      'last warning',
    ];

    final credentialWords = [
      'verify your account',
      'password',
      'login details',
      'account blocked',
      'account suspended',
      'reset your password',
      'otp',
      'pin number',
    ];

    final financialWords = [
      'bank account',
      'credit card',
      'debit card',
      'refund',
      'payment failed',
      'claim your prize',
      'you have won',
      'free reward',
    ];

    final actionWords = [
      'click here',
      'click the link',
      'open this link',
      'download now',
      'confirm your details',
      'send your otp',
    ];

    void detectWords(
      List<String> words,
      int points,
      String category,
    ) {
      final detected = words.where(text.contains).toList();

      if (detected.isNotEmpty) {
        riskScore += points;

        reasons.add(
          '$category detected: ${detected.join(', ')}',
        );
      }
    }

    detectWords(urgencyWords, 20, 'Urgency and pressure');
    detectWords(
      credentialWords,
      30,
      'Account or credential request',
    );
    detectWords(
      financialWords,
      25,
      'Financial or reward lure',
    );
    detectWords(
      actionWords,
      25,
      'Suspicious action request',
    );

    if (riskScore > 100) {
      riskScore = 100;
    }

    String verdict;
    String recommendation;

    if (riskScore >= 70) {
      verdict = 'HIGH RISK';

      recommendation =
          'Do not click links or share passwords, OTPs, or financial details. '
          'Verify the message through the official organization website or app.';
    } else if (riskScore >= 30) {
      verdict = 'SUSPICIOUS';

      recommendation =
          'Be cautious. Verify the sender independently before clicking links '
          'or providing personal information.';
    } else {
      verdict = 'LOW RISK';

      recommendation =
          'No major indicators were detected by this basic rule-based scan. '
          'This does not guarantee the message is safe.';
    }

    return jsonEncode({
      'riskScore': riskScore,
      'verdict': verdict,
      'reasons': reasons,
      'recommendation': recommendation,
      'analysisType': 'RULE_BASED',
      'disclaimer':
          'This is a prototype heuristic analyzer, not a definitive scam detector.',
    });
  }

  // =========================================================
  // VIRUSTOTAL URL ANALYZER
  // =========================================================

  Future<String> analyzeUrl(
    Session session,
    String url,
  ) async {
    final apiKey = Platform.environment['VIRUSTOTAL_API_KEY'];

    if (apiKey == null || apiKey.isEmpty) {
      return jsonEncode({
        'riskScore': 0,
        'verdict': 'CONFIGURATION ERROR',
        'reasons': [
          'VirusTotal API key is not configured in the backend environment.',
        ],
        'recommendation':
            'Configure the API key on the Serverpod backend.',
      });
    }

    final uri = Uri.tryParse(url.trim());

    if (uri == null ||
        !uri.hasScheme ||
        (uri.scheme != 'http' && uri.scheme != 'https') ||
        uri.host.isEmpty) {
      return jsonEncode({
        'riskScore': 0,
        'verdict': 'INVALID URL',
        'reasons': [
          'Please enter a valid HTTP or HTTPS URL.',
        ],
        'recommendation':
            'Check the URL and try again.',
      });
    }

    try {
      // Submit URL to VirusTotal
      final submitResponse = await http.post(
        Uri.parse(
          'https://www.virustotal.com/api/v3/urls',
        ),
        headers: {
          'x-apikey': apiKey,
          'content-type':
              'application/x-www-form-urlencoded',
        },
        body: {
          'url': uri.toString(),
        },
      ).timeout(const Duration(seconds: 20));

      if (submitResponse.statusCode != 200 &&
          submitResponse.statusCode != 201) {
        return jsonEncode({
          'riskScore': 0,
          'verdict': 'SCAN ERROR',
          'reasons': [
            'VirusTotal submission failed with HTTP ${submitResponse.statusCode}.',
          ],
          'recommendation':
              'Check the API key, quota, and backend internet connection.',
        });
      }

      final submitData = jsonDecode(submitResponse.body);

      final analysisId =
          submitData['data']?['id']?.toString();

      if (analysisId == null || analysisId.isEmpty) {
        return jsonEncode({
          'riskScore': 0,
          'verdict': 'SCAN ERROR',
          'reasons': [
            'VirusTotal did not return an analysis ID.',
          ],
        });
      }

      // Retrieve analysis report.
      // VirusTotal may need time to finish scanning.
      Map<String, dynamic>? report;

      for (int attempt = 0; attempt < 6; attempt++) {
        await Future.delayed(
          const Duration(seconds: 2),
        );

        final reportResponse = await http.get(
          Uri.parse(
            'https://www.virustotal.com/api/v3/analyses/$analysisId',
          ),
          headers: {
            'x-apikey': apiKey,
          },
        ).timeout(const Duration(seconds: 20));

        if (reportResponse.statusCode != 200) {
          return jsonEncode({
            'riskScore': 0,
            'verdict': 'REPORT ERROR',
            'reasons': [
              'VirusTotal report request failed with HTTP ${reportResponse.statusCode}.',
            ],
          });
        }

        report = jsonDecode(reportResponse.body)
            as Map<String, dynamic>;

        final status =
            report['data']?['attributes']?['status'];

        if (status == 'completed') {
          break;
        }
      }

      final attributes =
          report?['data']?['attributes'];

      if (attributes == null ||
          attributes['status'] != 'completed') {
        return jsonEncode({
          'riskScore': 0,
          'verdict': 'ANALYSIS PENDING',
          'reasons': [
            'VirusTotal accepted the URL, but the scan is not completed yet.',
          ],
          'recommendation':
              'Try scanning the URL again shortly.',
          'analysisType': 'VIRUSTOTAL',
        });
      }

      final stats =
          attributes['stats'] as Map<String, dynamic>? ?? {};

      final malicious = stats['malicious'] ?? 0;
      final suspicious = stats['suspicious'] ?? 0;
      final harmless = stats['harmless'] ?? 0;
      final undetected = stats['undetected'] ?? 0;
      final timeout = stats['timeout'] ?? 0;

      final total =
          malicious + suspicious + harmless + undetected + timeout;

      final riskScore = total > 0
          ? ((malicious + suspicious) * 100 / total).round()
          : 0;

      String verdict;
      String recommendation;

      if (malicious > 0) {
        verdict = 'MALICIOUS';

        recommendation =
            'Avoid visiting this URL. Security vendors have detected malicious activity.';
      } else if (suspicious > 0) {
        verdict = 'SUSPICIOUS';

        recommendation =
            'Avoid entering sensitive information. Security vendors have reported suspicious activity.';
      } else if (total == 0) {
        verdict = 'NO DATA';

        recommendation =
            'VirusTotal returned no meaningful detection results. Treat the URL cautiously.';
      } else {
        verdict = 'NO THREATS DETECTED';

        recommendation =
            'No threats were detected in this report. This does not guarantee the website is safe.';
      }

      return jsonEncode({
        'riskScore': riskScore,
        'verdict': verdict,
        'reasons': [
          'Malicious detections: $malicious',
          'Suspicious detections: $suspicious',
          'Harmless detections: $harmless',
          'Undetected: $undetected',
          'Timed out: $timeout',
        ],
        'recommendation': recommendation,
        'analysisType': 'VIRUSTOTAL',
        'disclaimer':
            'Threat intelligence results can change and are not a guarantee of safety.',
      });
    } catch (e) {
      return jsonEncode({
        'riskScore': 0,
        'verdict': 'SCAN ERROR',
        'reasons': [
          'Could not communicate with VirusTotal or retrieve its report.',
        ],
        'recommendation':
            'Check backend internet access and try again.',
      });
    }
  }
}