import '../../core/auth/session_controller.dart';
import '../../core/device/capture_context.dart';
import '../../core/http/endpoints.dart';
import '../../core/location/location_fix.dart';
import '../face/face_models.dart';
import 'clock_models.dart';

/// The server calls the Time Clock makes. Abstract so the controller and the
/// screen are tested against a scripted fake.
abstract class ClockApi {
  Future<ClockStatus> status();

  /// Ask for the liveness challenge a punch must answer. Issued BEFORE the
  /// on-device liveness runs, so the server's randomized sequence is what the
  /// employee has to perform and a pre-recorded attempt cannot have known it.
  Future<FaceChallenge> faceChallenge(String direction);

  /// Record a punch. Since 2026-09-13 the mobile clock is face-gated: [capture]
  /// carries the nonce, the embedding and the actions actually performed, and
  /// the server verifies all three before anything is written.
  Future<PunchResponse> punch({
    required String direction,
    required LocationFix fix,
    required FaceCapture capture,
  });

  Future<void> grantConsent();

  /// Send the reason for a late Time In / an early Time Out (migration 128).
  Future<void> submitReason({required int attendanceLogId, required String kind, required String reason});
}

/// The real thing: the mobile-only endpoints, through the session's guard so a
/// revoked switch or an expired token signs the phone out in one place.
class MobileClockApi implements ClockApi {
  final SessionController session;

  /// The phone's brand / model / Android version, sent with every punch (server
  /// migration 140) so a Face Check Review shows which phone a failed try was on.
  final Future<Map<String, dynamic>> Function() readDevice;

  const MobileClockApi(this.session, {this.readDevice = readAndroidDevice});

  /// Never throws and never delays a punch by more than a moment: the device is
  /// evidence only, and the clock goes without it.
  Future<Map<String, dynamic>> _device() async {
    try {
      return await readDevice().timeout(const Duration(seconds: 2));
    } catch (_) {
      return const {'platform': 'android'};
    }
  }

  @override
  Future<ClockStatus> status() => session.guard(() => session.client.get(
        Endpoints.mobileClockStatus,
        parse: (d) => ClockStatus.fromJson(d as Map<String, dynamic>),
      ));

  @override
  Future<FaceChallenge> faceChallenge(String direction) => session.guard(() => session.client.post(
        Endpoints.faceChallenge,
        body: {'direction': direction},
        parse: (d) => FaceChallenge.fromJson(d as Map<String, dynamic>),
      ));

  @override
  Future<PunchResponse> punch({
    required String direction,
    required LocationFix fix,
    required FaceCapture capture,
  }) async {
    final device = await _device();
    return session.guard(() => session.client.post(
          Endpoints.mobileClock,
          // The face payload and the geotag travel together: the server
          // refuses a punch missing either, so there is no request shape here
          // that could record a punch without both.
          body: {
            'direction': direction,
            'location': fix.toJson(),
            ...capture.toJson(),
            'capture': {'device': device},
          },
          parse: (d) => PunchResponse.fromJson(d as Map<String, dynamic>),
        ));
  }

  // The APP's own consent, not the web field clock's — see Endpoints.
  @override
  Future<void> grantConsent() => session.guard(() => session.client.post(Endpoints.mobileLocationConsent));

  @override
  Future<void> submitReason({required int attendanceLogId, required String kind, required String reason}) =>
      session.guard(() => session.client.post(
            Endpoints.attendanceReason(attendanceLogId),
            body: {'kind': kind, 'reason': reason},
          ));
}
