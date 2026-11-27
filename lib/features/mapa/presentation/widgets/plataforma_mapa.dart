import 'package:flutter/foundation.dart';

bool get usaSdkMapbox =>
    kIsWeb ||
    defaultTargetPlatform == TargetPlatform.android ||
    defaultTargetPlatform == TargetPlatform.iOS;
