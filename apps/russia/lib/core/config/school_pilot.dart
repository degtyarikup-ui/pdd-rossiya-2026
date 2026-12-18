import 'package:flutter/foundation.dart';

/// School enrolment stays in development builds. Release and profile builds
/// must ignore school links and cached membership, even with a stale define.
const schoolPilotEnabled =
    kDebugMode && bool.fromEnvironment('SCHOOL_PILOT', defaultValue: true);
