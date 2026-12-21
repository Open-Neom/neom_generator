import 'dart:math';
import 'dart:typed_data';

/// Immutable snapshot of optical (webcam/front-camera) breathing-rate analysis.
///
/// Computed 100% locally in RAM from vertical chest/shoulder micro-motion
/// (`0.07–0.42 Hz` => `4.2–25.2 RPM`). No video frames are stored or uploaded.
class NeomOpticalBreathSnapshot {
  final bool isTracking;
  final bool hasSubject;
  final double detectedBreathRpm;
  final int detectedBreathCount;
  final double confidence;
  final bool isInhaling;
  final double signalWave;

  const NeomOpticalBreathSnapshot({
    this.isTracking = false,
    this.hasSubject = false,
    this.detectedBreathRpm = 0.0,
    this.detectedBreathCount = 0,
    this.confidence = 0.0,
    this.isInhaling = false,
    this.signalWave = 0.0,
  });

  bool get hasBreathActivity =>
      detectedBreathRpm >= 4.0 && confidence >= 0.32;
}

/// Pure-Dart local optical respiration estimator from grayscale camera frames.
///
/// Tracks the vertical gradient-weighted center of mass of horizontal contours
/// (shoulders, collar, upper chest) inside the lower-center torso ROI. Because
/// it measures edge vertical position rather than raw brightness, it is robust
/// to global lighting flicker and completely immune to speaker audio playback.
class NeomOpticalBreathAnalyzer {
  static const double _sampleHz = 10.0;
  static const double _bucketDt = 1.0 / _sampleHz;
  static const int _maxBufferLen = 320; // 32 s @ 10 Hz
  static const int _minLag = 24; // 2.4 s -> 25 RPM max
  static const int _maxLag = 150; // 15.0 s -> 4 RPM min

  final List<double> _rawY = [];
  double _bucketAccum = 0.0;
  double _bucketSum = 0.0;
  int _bucketCount = 0;

  double? _lastCentroidY;
  bool _hasSubject = false;
  double _rpm = 0.0;
  double _confidence = 0.0;
  int _breathCount = 0;
  bool _isInhaling = false;
  double _signalWave = 0.0;
  bool _wasAboveMid = false;
  double _elapsedSeconds = 0.0;
  double _lastPeakTime = -10.0;
  int _evalCounter = 0;

  void reset() {
    _rawY.clear();
    _bucketAccum = 0.0;
    _bucketSum = 0.0;
    _bucketCount = 0;
    _lastCentroidY = null;
    _hasSubject = false;
    _rpm = 0.0;
    _confidence = 0.0;
    _breathCount = 0;
    _isInhaling = false;
    _signalWave = 0.0;
    _wasAboveMid = false;
    _elapsedSeconds = 0.0;
    _lastPeakTime = -10.0;
    _evalCounter = 0;
  }

  /// Processes one compact grayscale luminance frame (`width * height` bytes).
  void processLuminanceFrame(
    Uint8List lumaBytes, {
    required int width,
    required int height,
    required double dtSeconds,
  }) {
    if (width < 8 || height < 8 || lumaBytes.length < width * height) return;
    if (dtSeconds <= 0 || dtSeconds > 1.5) return;

    // Upper-torso / shoulder & chest band (middle 64% width, lower 48% height).
    final x0 = (width * 0.18).floor().clamp(0, width - 2);
    final x1 = (width * 0.82).ceil().clamp(x0 + 1, width);
    final y0 = (height * 0.42).floor().clamp(1, height - 3);
    final y1 = (height * 0.92).ceil().clamp(y0 + 3, height - 1);
    final rowCount = y1 - y0;
    final colCount = x1 - x0;

    final rowMean = Float64List(rowCount);
    double sum = 0.0;
    double sumSq = 0.0;
    int totalPx = 0;

    for (int r = 0; r < rowCount; r++) {
      final rowOffset = (y0 + r) * width;
      double rSum = 0.0;
      for (int x = x0; x < x1; x++) {
        final v = lumaBytes[rowOffset + x].toDouble();
        rSum += v;
        sum += v;
        sumSq += v * v;
        totalPx++;
      }
      rowMean[r] = rSum / colCount;
    }

    final mean = totalPx > 0 ? sum / totalPx : 0.0;
    final variance =
        totalPx > 0 ? max(0.0, (sumSq / totalPx) - mean * mean) : 0.0;
    final hasSubject = variance >= 30.0; // stdDev >= ~5.5 luma levels
    _hasSubject = hasSubject;
    if (!hasSubject) return;

    // Vertical edge-weighted center of mass tracks shoulder/chest elevation.
    double weightedY = 0.0;
    double weightSum = 0.0;
    for (int r = 1; r < rowCount - 1; r++) {
      final grad = (rowMean[r + 1] - rowMean[r - 1]).abs();
      final w = grad * grad;
      weightedY += r * w;
      weightSum += w;
    }

    if (weightSum < 1e-4) return;
    final centroidY = weightedY / weightSum;
    processChestDisplacementSample(
      centroidY,
      dtSeconds: dtSeconds,
      hasSubject: true,
    );
  }

  /// Directly feeds a vertical chest/shoulder position sample in pixels.
  /// Lower `y` (moving up in image coordinates) corresponds to inhalation.
  void processChestDisplacementSample(
    double centroidY, {
    required double dtSeconds,
    bool hasSubject = true,
  }) {
    if (!centroidY.isFinite || dtSeconds <= 0 || dtSeconds > 1.5) return;
    _hasSubject = hasSubject;
    if (!hasSubject) return;

    // Suppress sudden large body shifts (artifact clamp) so chair repositioning
    // does not inject false oscillation peaks.
    double filteredY = centroidY;
    if (_lastCentroidY != null) {
      final delta = centroidY - _lastCentroidY!;
      if (delta.abs() > 2.2) {
        filteredY = _lastCentroidY! + delta.sign * 0.45;
      }
    }
    _lastCentroidY = filteredY;

    _elapsedSeconds += dtSeconds;
    _bucketAccum += dtSeconds;
    _bucketSum += filteredY;
    _bucketCount++;

    while (_bucketAccum >= _bucketDt) {
      _bucketAccum -= _bucketDt;
      final avgY = _bucketCount > 0 ? _bucketSum / _bucketCount : filteredY;
      _pushUniformSample(avgY);
      _bucketSum = avgY;
      _bucketCount = 1;
    }
  }

  void _pushUniformSample(double ySample) {
    _rawY.add(ySample);
    if (_rawY.length > _maxBufferLen) {
      _rawY.removeAt(0);
    }
    final n = _rawY.length;
    if (n < 15) return;

    // Slow baseline (up to 10 s moving average) for bandpass detrending.
    final baseWin = min(n, 100);
    double baseSum = 0.0;
    for (int i = n - baseWin; i < n; i++) {
      baseSum += _rawY[i];
    }
    final baseline = baseSum / baseWin;

    // 3-tap smoothed inverted signal: positive => chest rising (inhaling).
    final fast = (_rawY[n - 1] + _rawY[n - 2] + _rawY[n - 3]) / 3.0;
    final rising = baseline - fast;

    // Estimate local amplitude over last 12 s to normalize live wave & detect peaks.
    final ampWin = min(n, 120);
    double sumSq = 0.0;
    for (int i = n - ampWin; i < n; i++) {
      final d = baseline - _rawY[i];
      sumSq += d * d;
    }
    final stdDev = sqrt(sumSq / ampWin);

    if (stdDev > 0.015) {
      _signalWave = (rising / (stdDev * 2.0)).clamp(-1.0, 1.0);
      _isInhaling = _signalWave > 0.15;
      final abovePeak = _signalWave > 0.45;
      if (abovePeak && !_wasAboveMid && (_elapsedSeconds - _lastPeakTime) >= 2.2) {
        _breathCount++;
        _lastPeakTime = _elapsedSeconds;
      }
      _wasAboveMid = abovePeak;
    } else {
      _signalWave *= 0.8;
      _isInhaling = false;
    }

    // Recompute autocorrelation RPM every 0.5 s once >= 9 s of signal is buffered.
    _evalCounter++;
    if (_evalCounter >= 5 && n >= 90) {
      _evalCounter = 0;
      _estimateCadence();
    }
  }

  void _estimateCadence() {
    final n = _rawY.length;
    if (n < 90) return;

    // Build detrended + 3-tap smoothed series.
    double mean = 0.0;
    for (int i = 0; i < n; i++) {
      mean += _rawY[i];
    }
    mean /= n;

    // Also remove linear drift (user slowly slouching over 30 s).
    final half = (n - 1) * 0.5;
    double cov = 0.0;
    double varX = 0.0;
    for (int i = 0; i < n; i++) {
      final dx = i - half;
      cov += dx * (_rawY[i] - mean);
      varX += dx * dx;
    }
    final slope = varX > 1e-6 ? cov / varX : 0.0;

    final sig = Float64List(n);
    for (int i = 0; i < n; i++) {
      sig[i] = (mean + slope * (i - half)) - _rawY[i];
    }

    // Light 3-tap smoothing (~0.3 s).
    final smooth = Float64List(n);
    double energy = 0.0;
    for (int i = 0; i < n; i++) {
      final prev = i > 0 ? sig[i - 1] : sig[i];
      final next = i < n - 1 ? sig[i + 1] : sig[i];
      final v = (prev + sig[i] + next) / 3.0;
      smooth[i] = v;
      energy += v * v;
    }

    final rms = sqrt(energy / n);
    if (rms < 0.015) {
      _confidence *= 0.8;
      return;
    }

    final maxLag = min(_maxLag, n ~/ 2);
    if (maxLag <= _minLag + 2) return;

    final corrs = Float64List(maxLag + 1);
    double globalBest = 0.0;
    int globalBestLag = 0;

    for (int lag = _minLag; lag <= maxLag; lag++) {
      final len = n - lag;
      double num = 0.0;
      double denA = 0.0;
      double denB = 0.0;
      for (int i = 0; i < len; i++) {
        final a = smooth[i];
        final b = smooth[i + lag];
        num += a * b;
        denA += a * a;
        denB += b * b;
      }
      final den = sqrt(denA * denB);
      final c = den > 1e-9 ? (num / den) : 0.0;
      corrs[lag] = c;
      if (c > globalBest) {
        globalBest = c;
        globalBestLag = lag;
      }
    }

    if (globalBest < 0.34 || globalBestLag <= 0) {
      _confidence = max(0.0, globalBest.clamp(0.0, 1.0));
      return;
    }

    // Prefer the first strong local peak (>= 84% of global max) so we report
    // the fundamental breath period T rather than 2*T.
    int chosenLag = globalBestLag;
    double chosenCorr = globalBest;
    final acceptFloor = max(0.34, globalBest * 0.84);
    for (int lag = _minLag + 1; lag < maxLag; lag++) {
      final c = corrs[lag];
      if (c >= acceptFloor && c >= corrs[lag - 1] && c >= corrs[lag + 1]) {
        chosenLag = lag;
        chosenCorr = c;
        break;
      }
    }

    // Parabolic refinement around chosenLag for smooth sub-sample RPM.
    double refinedLag = chosenLag.toDouble();
    if (chosenLag > _minLag && chosenLag < maxLag) {
      final y0 = corrs[chosenLag - 1];
      final y1 = corrs[chosenLag];
      final y2 = corrs[chosenLag + 1];
      final denom = 2.0 * (y0 - 2.0 * y1 + y2);
      if (denom.abs() > 1e-6) {
        final shift = ((y0 - y2) / denom).clamp(-0.5, 0.5);
        refinedLag += shift;
      }
    }

    final rawRpm = (60.0 / (refinedLag * _bucketDt)).clamp(4.0, 25.0);
    _rpm = _rpm <= 0.0 ? rawRpm : (_rpm * 0.70 + rawRpm * 0.30);
    _confidence = chosenCorr.clamp(0.0, 1.0);
  }

  NeomOpticalBreathSnapshot buildSnapshot({required bool isTracking}) {
    return NeomOpticalBreathSnapshot(
      isTracking: isTracking,
      hasSubject: isTracking && _hasSubject,
      detectedBreathRpm: _rpm,
      detectedBreathCount: _breathCount,
      confidence: _confidence,
      isInhaling: isTracking && _isInhaling,
      signalWave: isTracking ? _signalWave : 0.0,
    );
  }
}
