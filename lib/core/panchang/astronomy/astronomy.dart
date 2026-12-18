// Sun and Moon positions, sunrise/sunset and moonrise/moonset.
//
// A Dart port of the parts of "astronomy-engine" 2.1.19 (astronomy.js) that
// the website's Panchang engine uses, keeping the names and structure of the
// original so it can be compared line by line:
//   AstroTime, DeltaT_EspenakMeeus, iau2000b, e_tilt, CalcMoon, GeoMoon,
//   CalcVsop (Earth), CorrectLightTravel / BackdatePosition / GeoVector,
//   precession, nutation, Ecliptic, Equator, Horizon, Search, QuadInterp,
//   SearchRiseSet.
//
// Astronomy library (c) 2019-2023 Don Cross <cosinekitty@gmail.com>, MIT
// License. See lib/core/panchang/LICENSES.md for the full notice.
//
// Pure Dart: no Flutter imports.
//
// ignore_for_file: non_constant_identifier_names, constant_identifier_names
import 'dart:math' as math;

import 'moon_terms.dart';
import 'vsop_earth.dart';

const double deg2rad = 0.017453292519943296;
const double rad2deg = 57.295779513082321;
const double hour2rad = 0.2617993877991494365;
const double rad2hour = 3.819718634205488;
const double cAuDay = 173.1446326846693;
const double kmPerAu = 1.4959787069098932e+8;

const double _daysPerTropicalYear = 365.24217;
const int _j2000Millis = 946728000000; // 2000-01-01T12:00:00Z
const double _pi2 = 2 * math.pi;
const double _arc = 3600 * (180 / math.pi);
const double _asec2rad = 4.848136811095359935899141e-6;
const double _asec360 = 2 * 180 * 60 * 60;
const double _secondsPerDay = 24 * 3600;
const double _solarDaysPerSiderealDay = 0.9972695717592592;
const double _sunRadiusAu = 695700.0 / kmPerAu;
const double _earthFlattening = 0.996647180302104;
const double _earthFlatteningSquared = _earthFlattening * _earthFlattening;
const double _earthEquatorialRadiusKm = 6378.1366;
const double _earthEquatorialRadiusAu = _earthEquatorialRadiusKm / kmPerAu;
const double _moonEquatorialRadiusAu = 1738.1 / kmPerAu;
const double _refractionNearHorizon = 34 / 60;
const double _daysPerMillennium = 365250;

enum Body { sun, moon }

class Observer {
  final double latitude;
  final double longitude;
  final double height;
  const Observer(this.latitude, this.longitude, this.height);
}

/// Dart's `%` on doubles is never negative; JavaScript's keeps the sign of the
/// dividend. The original relies on the JavaScript behaviour.
double _jsMod(double a, double b) => a.remainder(b);

double _frac(double x) => x - x.floorToDouble();

double deltaTEspenakMeeus(double ut) {
  double u, u2, u3, u4, u5, u6, u7;
  final y = 2000 + ((ut - 14) / _daysPerTropicalYear);
  if (y < -500) {
    u = (y - 1820) / 100;
    return -20 + (32 * u * u);
  }
  if (y < 500) {
    u = y / 100;
    u2 = u * u;
    u3 = u * u2;
    u4 = u2 * u2;
    u5 = u2 * u3;
    u6 = u3 * u3;
    return 10583.6 - 1014.41 * u + 33.78311 * u2 - 5.952053 * u3 - 0.1798452 * u4 + 0.022174192 * u5 + 0.0090316521 * u6;
  }
  if (y < 1600) {
    u = (y - 1000) / 100;
    u2 = u * u;
    u3 = u * u2;
    u4 = u2 * u2;
    u5 = u2 * u3;
    u6 = u3 * u3;
    return 1574.2 - 556.01 * u + 71.23472 * u2 + 0.319781 * u3 - 0.8503463 * u4 - 0.005050998 * u5 + 0.0083572073 * u6;
  }
  if (y < 1700) {
    u = y - 1600;
    u2 = u * u;
    u3 = u * u2;
    return 120 - 0.9808 * u - 0.01532 * u2 + u3 / 7129.0;
  }
  if (y < 1800) {
    u = y - 1700;
    u2 = u * u;
    u3 = u * u2;
    u4 = u2 * u2;
    return 8.83 + 0.1603 * u - 0.0059285 * u2 + 0.00013336 * u3 - u4 / 1174000;
  }
  if (y < 1860) {
    u = y - 1800;
    u2 = u * u;
    u3 = u * u2;
    u4 = u2 * u2;
    u5 = u2 * u3;
    u6 = u3 * u3;
    u7 = u3 * u4;
    return 13.72 - 0.332447 * u + 0.0068612 * u2 + 0.0041116 * u3 - 0.00037436 * u4 + 0.0000121272 * u5 - 0.0000001699 * u6 + 0.000000000875 * u7;
  }
  if (y < 1900) {
    u = y - 1860;
    u2 = u * u;
    u3 = u * u2;
    u4 = u2 * u2;
    u5 = u2 * u3;
    return 7.62 + 0.5737 * u - 0.251754 * u2 + 0.01680668 * u3 - 0.0004473624 * u4 + u5 / 233174;
  }
  if (y < 1920) {
    u = y - 1900;
    u2 = u * u;
    u3 = u * u2;
    u4 = u2 * u2;
    return -2.79 + 1.494119 * u - 0.0598939 * u2 + 0.0061966 * u3 - 0.000197 * u4;
  }
  if (y < 1941) {
    u = y - 1920;
    u2 = u * u;
    u3 = u * u2;
    return 21.20 + 0.84493 * u - 0.076100 * u2 + 0.0020936 * u3;
  }
  if (y < 1961) {
    u = y - 1950;
    u2 = u * u;
    u3 = u * u2;
    return 29.07 + 0.407 * u - u2 / 233 + u3 / 2547;
  }
  if (y < 1986) {
    u = y - 1975;
    u2 = u * u;
    u3 = u * u2;
    return 45.45 + 1.067 * u - u2 / 260 - u3 / 718;
  }
  if (y < 2005) {
    u = y - 2000;
    u2 = u * u;
    u3 = u * u2;
    u4 = u2 * u2;
    u5 = u2 * u3;
    return 63.86 + 0.3345 * u - 0.060374 * u2 + 0.0017275 * u3 + 0.000651814 * u4 + 0.00002373599 * u5;
  }
  if (y < 2050) {
    u = y - 2000;
    return 62.92 + 0.32217 * u + 0.005589 * u * u;
  }
  if (y < 2150) {
    u = (y - 1820) / 100;
    return -20 + 32 * u * u - 0.5628 * (2150 - y);
  }
  u = (y - 1820) / 100;
  return -20 + (32 * u * u);
}

/// A moment: `ut` days since J2000 (UT), `tt` the same in terrestrial time.
class AstroTime {
  final double ut;
  final double tt;
  const AstroTime._(this.ut, this.tt);

  factory AstroTime.fromUt(double ut) => AstroTime._(ut, ut + deltaTEspenakMeeus(ut) / 86400);

  /// From a JavaScript-style `Date` value (UTC milliseconds).
  factory AstroTime.fromMillis(int millis) => AstroTime.fromUt((millis - _j2000Millis) / 86400000);

  /// The `.date` of the original: milliseconds, truncated.
  int get millis => (_j2000Millis + ut * 86400000).truncate();

  AstroTime addDays(double days) => AstroTime.fromUt(ut + days);
}

class _Tilt {
  final double tt, dpsi, deps, ee, mobl, tobl;
  const _Tilt(this.tt, this.dpsi, this.deps, this.ee, this.mobl, this.tobl);
}

({double dpsi, double deps}) _iau2000b(AstroTime time) {
  double mod(double x) => _jsMod(x, _asec360) * _asec2rad;
  final t = time.tt / 36525;
  final elp = mod(1287104.79305 + t * 129596581.0481);
  final f = mod(335779.526232 + t * 1739527262.8478);
  final d = mod(1072260.70369 + t * 1602961601.2090);
  final om = mod(450160.398036 - t * 6962890.5431);
  var sarg = math.sin(om);
  var carg = math.cos(om);
  var dp = (-172064161.0 - 174666.0 * t) * sarg + 33386.0 * carg;
  var de = (92052331.0 + 9086.0 * t) * carg + 15377.0 * sarg;
  var arg = 2.0 * (f - d + om);
  sarg = math.sin(arg);
  carg = math.cos(arg);
  dp += (-13170906.0 - 1675.0 * t) * sarg - 13696.0 * carg;
  de += (5730336.0 - 3015.0 * t) * carg - 4587.0 * sarg;
  arg = 2.0 * (f + om);
  sarg = math.sin(arg);
  carg = math.cos(arg);
  dp += (-2276413.0 - 234.0 * t) * sarg + 2796.0 * carg;
  de += (978459.0 - 485.0 * t) * carg + 1374.0 * sarg;
  arg = 2.0 * om;
  sarg = math.sin(arg);
  carg = math.cos(arg);
  dp += (2074554.0 + 207.0 * t) * sarg - 698.0 * carg;
  de += (-897492.0 + 470.0 * t) * carg - 291.0 * sarg;
  sarg = math.sin(elp);
  carg = math.cos(elp);
  dp += (1475877.0 - 3633.0 * t) * sarg + 11817.0 * carg;
  de += (73871.0 - 184.0 * t) * carg - 1924.0 * sarg;
  return (dpsi: -0.000135 + (dp * 1.0e-7), deps: 0.000388 + (de * 1.0e-7));
}

double _meanObliq(AstroTime time) {
  final t = time.tt / 36525;
  final asec = (((((-0.0000000434 * t - 0.000000576) * t + 0.00200340) * t - 0.0001831) * t - 46.836769) * t + 84381.406);
  return asec / 3600.0;
}

_Tilt? _tiltCache;
_Tilt _eTilt(AstroTime time) {
  final c = _tiltCache;
  if (c != null && (c.tt - time.tt).abs() <= 1.0e-6) return c;
  final nut = _iau2000b(time);
  final meanOb = _meanObliq(time);
  final trueOb = meanOb + (nut.deps / 3600);
  return _tiltCache = _Tilt(time.tt, nut.dpsi, nut.deps, nut.dpsi * math.cos(meanOb * deg2rad) / 15, meanOb, trueOb);
}

List<double> _oblEcl2EquVec(double oblDegrees, List<double> pos) {
  final obl = oblDegrees * deg2rad;
  final cosObl = math.cos(obl);
  final sinObl = math.sin(obl);
  return [pos[0], pos[1] * cosObl - pos[2] * sinObl, pos[1] * sinObl + pos[2] * cosObl];
}

// ---------------------------------------------------------------------------
// Moon (Chapront ELP-style series as implemented in astronomy-engine CalcMoon)
// ---------------------------------------------------------------------------

class _MoonResult {
  final double lon, lat, dist;
  const _MoonResult(this.lon, this.lat, this.dist);
}

_MoonResult _calcMoon(AstroTime time) {
  final T = time.tt / 36525;
  double sine(double phi) => math.sin(_pi2 * phi);

  // co[j + 6][i], si[j + 6][i] for j in -6..6, i in 1..4.
  final co = List.generate(13, (_) => List<double>.filled(5, 0));
  final si = List.generate(13, (_) => List<double>.filled(5, 0));

  final T2 = T * T;
  var dlam = 0.0, ds = 0.0, gam1c = 0.0, sinpi = 3422.7000;
  final s1 = sine(0.19833 + 0.05611 * T);
  final s2 = sine(0.27869 + 0.04508 * T);
  final s3 = sine(0.16827 - 0.36903 * T);
  final s4 = sine(0.34734 - 5.37261 * T);
  final s5 = sine(0.10498 - 5.37899 * T);
  final s6 = sine(0.42681 - 0.41855 * T);
  final s7 = sine(0.14943 - 5.37511 * T);
  final dl0 = 0.84 * s1 + 0.31 * s2 + 14.27 * s3 + 7.26 * s4 + 0.28 * s5 + 0.24 * s6;
  final dl = 2.94 * s1 + 0.31 * s2 + 14.27 * s3 + 9.34 * s4 + 1.12 * s5 + 0.83 * s6;
  final dls = -6.40 * s1 - 1.89 * s6;
  final df = 0.21 * s1 + 0.31 * s2 + 14.27 * s3 - 88.70 * s4 - 15.30 * s5 + 0.24 * s6 - 1.86 * s7;
  final dd = dl0 - dls;
  final dgam = (-3332E-9 * sine(0.59734 - 5.37261 * T) - 539E-9 * sine(0.35498 - 5.37899 * T) - 64E-9 * sine(0.39943 - 5.37511 * T));
  final l0 = _pi2 * _frac(0.60643382 + 1336.85522467 * T - 0.00000313 * T2) + dl0 / _arc;
  final l = _pi2 * _frac(0.37489701 + 1325.55240982 * T + 0.00002565 * T2) + dl / _arc;
  final ls = _pi2 * _frac(0.99312619 + 99.99735956 * T - 0.00000044 * T2) + dls / _arc;
  final f = _pi2 * _frac(0.25909118 + 1342.22782980 * T - 0.00000892 * T2) + df / _arc;
  final d = _pi2 * _frac(0.82736186 + 1236.85308708 * T - 0.00000397 * T2) + dd / _arc;

  for (var i = 1; i <= 4; ++i) {
    double arg, fac;
    int max;
    switch (i) {
      case 1:
        arg = l;
        max = 4;
        fac = 1.000002208;
      case 2:
        arg = ls;
        max = 3;
        fac = 0.997504612 - 0.002495388 * T;
      case 3:
        arg = f;
        max = 4;
        fac = 1.000002708 + 139.978 * dgam;
      default:
        arg = d;
        max = 6;
        fac = 1.0;
    }
    co[6][i] = 1;
    co[7][i] = math.cos(arg) * fac;
    si[6][i] = 0;
    si[7][i] = math.sin(arg) * fac;
    for (var j = 2; j <= max; ++j) {
      final c1 = co[j - 1 + 6][i], s1_ = si[j - 1 + 6][i], c2 = co[7][i], s2_ = si[7][i];
      co[j + 6][i] = c1 * c2 - s1_ * s2_;
      si[j + 6][i] = s1_ * c2 + c1 * s2_;
    }
    for (var j = 1; j <= max; ++j) {
      co[-j + 6][i] = co[j + 6][i];
      si[-j + 6][i] = -si[j + 6][i];
    }
  }

  // Term(p, q, r, s): product of the four factors, as (x, y) = (cos, sin).
  ({double x, double y}) term(int p, int q, int r, int s) {
    var x = 1.0, y = 0.0;
    final idx = [0, p, q, r, s];
    for (var k = 1; k <= 4; ++k) {
      if (idx[k] != 0) {
        final c2 = co[idx[k] + 6][k], s2_ = si[idx[k] + 6][k];
        final nx = x * c2 - y * s2_;
        final ny = y * c2 + x * s2_;
        x = nx;
        y = ny;
      }
    }
    return (x: x, y: y);
  }

  for (final t in moonSolTerms) {
    final r = term(t[4].toInt(), t[5].toInt(), t[6].toInt(), t[7].toInt());
    dlam += t[0] * r.y;
    ds += t[1] * r.y;
    gam1c += t[2] * r.x;
    sinpi += t[3] * r.x;
  }
  var n = 0.0;
  for (final t in moonLatTerms) {
    n += t[0] * term(t[1].toInt(), t[2].toInt(), t[3].toInt(), t[4].toInt()).y;
  }
  dlam += (0.82 * sine(0.7736 - 62.5512 * T) + 0.31 * sine(0.0466 - 125.1025 * T) +
      0.35 * sine(0.5785 - 25.1042 * T) + 0.66 * sine(0.4591 + 1335.8075 * T) +
      0.64 * sine(0.3130 - 91.5680 * T) + 1.14 * sine(0.1480 + 1331.2898 * T) +
      0.21 * sine(0.5918 + 1056.5859 * T) + 0.44 * sine(0.5784 + 1322.8595 * T) +
      0.24 * sine(0.2275 - 5.7374 * T) + 0.28 * sine(0.2965 + 2.6929 * T) +
      0.33 * sine(0.3132 + 6.3368 * T));
  final S = f + ds / _arc;
  final latSeconds = (1.000002708 + 139.978 * dgam) * (18518.511 + 1.189 + gam1c) * math.sin(S) - 6.24 * math.sin(3 * S) + n;
  return _MoonResult(
    _pi2 * _frac((l0 + dlam / _arc) / _pi2),
    (math.pi / (180 * 3600)) * latSeconds,
    (_arc * _earthEquatorialRadiusAu) / (0.999953253 * sinpi),
  );
}

// ---------------------------------------------------------------------------
// Rotations (precession, nutation)
// ---------------------------------------------------------------------------

typedef _Rot = List<List<double>>;

List<double> _rotate(_Rot rot, List<double> vec) => [
      rot[0][0] * vec[0] + rot[1][0] * vec[1] + rot[2][0] * vec[2],
      rot[0][1] * vec[0] + rot[1][1] * vec[1] + rot[2][1] * vec[2],
      rot[0][2] * vec[0] + rot[1][2] * vec[1] + rot[2][2] * vec[2],
    ];

/// `into2000` true: from the epoch to J2000; false: from J2000 to the epoch.
_Rot _precessionRot(AstroTime time, bool into2000) {
  final t = time.tt / 36525;
  var eps0 = 84381.406;
  var psia = (((((-0.0000000951 * t + 0.000132851) * t - 0.00114045) * t - 1.0790069) * t + 5038.481507) * t);
  var omegaa = (((((0.0000003337 * t - 0.000000467) * t - 0.00772503) * t + 0.0512623) * t - 0.025754) * t + eps0);
  var chia = (((((-0.0000000560 * t + 0.000170663) * t - 0.00121197) * t - 2.3814292) * t + 10.556403) * t);
  eps0 *= _asec2rad;
  psia *= _asec2rad;
  omegaa *= _asec2rad;
  chia *= _asec2rad;
  final sa = math.sin(eps0), ca = math.cos(eps0);
  final sb = math.sin(-psia), cb = math.cos(-psia);
  final sc = math.sin(-omegaa), cc = math.cos(-omegaa);
  final sd = math.sin(chia), cd = math.cos(chia);
  final xx = cd * cb - sb * sd * cc;
  final yx = cd * sb * ca + sd * cc * cb * ca - sa * sd * sc;
  final zx = cd * sb * sa + sd * cc * cb * sa + ca * sd * sc;
  final xy = -sd * cb - sb * cd * cc;
  final yy = -sd * sb * ca + cd * cc * cb * ca - sa * cd * sc;
  final zy = -sd * sb * sa + cd * cc * cb * sa + ca * cd * sc;
  final xz = sb * sc;
  final yz = -sc * cb * ca - sa * cc;
  final zz = -sc * cb * sa + cc * ca;
  if (into2000) {
    return [
      [xx, yx, zx],
      [xy, yy, zy],
      [xz, yz, zz],
    ];
  }
  return [
    [xx, xy, xz],
    [yx, yy, yz],
    [zx, zy, zz],
  ];
}

List<double> _precession(List<double> pos, AstroTime time, bool into2000) => _rotate(_precessionRot(time, into2000), pos);

/// `into2000` true: of-date to J2000; false: J2000 to of-date.
_Rot _nutationRot(AstroTime time, bool into2000) {
  final tilt = _eTilt(time);
  final oblm = tilt.mobl * deg2rad;
  final oblt = tilt.tobl * deg2rad;
  final psi = tilt.dpsi * _asec2rad;
  final cobm = math.cos(oblm), sobm = math.sin(oblm);
  final cobt = math.cos(oblt), sobt = math.sin(oblt);
  final cpsi = math.cos(psi), spsi = math.sin(psi);
  final xx = cpsi;
  final yx = -spsi * cobm;
  final zx = -spsi * sobm;
  final xy = spsi * cobt;
  final yy = cpsi * cobm * cobt + sobm * sobt;
  final zy = cpsi * sobm * cobt - cobm * sobt;
  final xz = spsi * sobt;
  final yz = cpsi * cobm * sobt - sobm * cobt;
  final zz = cpsi * sobm * sobt + cobm * cobt;
  if (!into2000) {
    return [
      [xx, xy, xz],
      [yx, yy, yz],
      [zx, zy, zz],
    ];
  }
  return [
    [xx, yx, zx],
    [xy, yy, zy],
    [xz, yz, zz],
  ];
}

List<double> _nutation(List<double> pos, AstroTime time, bool into2000) => _rotate(_nutationRot(time, into2000), pos);

List<double> _gyration(List<double> pos, AstroTime time, bool into2000) => into2000
    ? _precession(_nutation(pos, time, true), time, true)
    : _nutation(_precession(pos, time, false), time, false);

// ---------------------------------------------------------------------------
// Earth rotation, observer
// ---------------------------------------------------------------------------

double _era(AstroTime time) {
  final thet1 = 0.7790572732640 + 0.00273781191135448 * time.ut;
  final thet3 = _jsMod(time.ut, 1);
  var theta = 360 * _jsMod(thet1 + thet3, 1);
  if (theta < 0) theta += 360;
  return theta;
}

double _siderealTime(AstroTime time) {
  final t = time.tt / 36525;
  final eqeq = 15 * _eTilt(time).ee;
  final theta = _era(time);
  final st = (eqeq + 0.014506 + ((((-0.0000000368 * t - 0.000029956) * t - 0.00000044) * t + 1.3915817) * t + 4612.156534) * t);
  var gst = _jsMod(st / 3600 + theta, 360) / 15;
  if (gst < 0) gst += 24;
  return gst;
}

List<double> _terraPos(Observer observer, double st) {
  final phi = observer.latitude * deg2rad;
  final sinphi = math.sin(phi);
  final cosphi = math.cos(phi);
  final c = 1 / _hypot2(cosphi, _earthFlattening * sinphi);
  final s = _earthFlatteningSquared * c;
  final htKm = observer.height / 1000;
  final ach = _earthEquatorialRadiusKm * c + htKm;
  final ash = _earthEquatorialRadiusKm * s + htKm;
  final stlocl = (15 * st + observer.longitude) * deg2rad;
  final sinst = math.sin(stlocl);
  final cosst = math.cos(stlocl);
  return [ach * cosphi * cosst / kmPerAu, ach * cosphi * sinst / kmPerAu, ash * sinphi / kmPerAu];
}

double _hypot2(double a, double b) => math.sqrt(a * a + b * b);
double _hypot3(double a, double b, double c) => math.sqrt(a * a + b * b + c * c);

List<double> _geoPos(AstroTime time, Observer observer) {
  final gast = _siderealTime(time);
  final pos = _terraPos(observer, gast);
  return _gyration(pos, time, true);
}

// ---------------------------------------------------------------------------
// Vectors: Moon, Earth (VSOP87), light travel, aberration
// ---------------------------------------------------------------------------

double _vsopFormula(List<List<List<double>>> formula, double t, bool clampAngle) {
  var tpower = 1.0;
  var coord = 0.0;
  for (final series in formula) {
    var sum = 0.0;
    for (final term in series) {
      sum += term[0] * math.cos(term[1] + (t * term[2]));
    }
    var incr = tpower * sum;
    if (clampAngle) incr = _jsMod(incr, _pi2);
    coord += incr;
    tpower *= t;
  }
  return coord;
}

/// Heliocentric position of the Earth, J2000 equatorial (AU).
List<double> _calcVsopEarth(AstroTime time) {
  final t = time.tt / _daysPerMillennium;
  final lon = _vsopFormula(vsopEarth[0], t, true);
  final lat = _vsopFormula(vsopEarth[1], t, false);
  final rad = _vsopFormula(vsopEarth[2], t, false);
  final rCosLat = rad * math.cos(lat);
  final ex = rCosLat * math.cos(lon);
  final ey = rCosLat * math.sin(lon);
  final ez = rad * math.sin(lat);
  return [
    ex + 0.000000440360 * ey - 0.000000190919 * ez,
    -0.000000479966 * ex + 0.917482137087 * ey - 0.397776982902 * ez,
    0.397776982902 * ey + 0.917482137087 * ez,
  ];
}

List<double> _geoMoon(AstroTime time) {
  final moon = _calcMoon(time);
  final distCosLat = moon.dist * math.cos(moon.lat);
  final gepos = [distCosLat * math.cos(moon.lon), distCosLat * math.sin(moon.lon), moon.dist * math.sin(moon.lat)];
  final mpos1 = _oblEcl2EquVec(_meanObliq(time), gepos);
  return _precession(mpos1, time, true);
}

/// Geocentric J2000 equatorial vector of the Sun or Moon, with light-travel
/// time and aberration (GeoVector(body, date, true)).
List<double> geoVector(Body body, AstroTime time) {
  if (body == Body.moon) return _geoMoon(time);
  // BackdatePosition(time, Earth, Sun, aberration = true) via CorrectLightTravel.
  var ltime = time;
  var dt = 0.0;
  for (var iter = 0; iter < 10; ++iter) {
    final e = _calcVsopEarth(ltime);
    // Sun is at the heliocentric origin: target - observer.
    final pos = [0.0 - e[0], 0.0 - e[1], 0.0 - e[2]];
    final lt = _hypot3(pos[0], pos[1], pos[2]) / cAuDay;
    final ltime2 = time.addDays(-lt);
    dt = (ltime2.tt - ltime.tt).abs();
    if (dt < 1.0e-9) return pos;
    ltime = ltime2;
  }
  throw StateError('Light-travel time solver did not converge: dt = $dt');
}

/// Apparent (true equinox of date) ecliptic longitude in degrees:
/// `Ecliptic(GeoVector(body, date, true)).elon`.
double eclipticLongitude(Body body, AstroTime time) {
  final eqj = geoVector(body, time);
  final et = _eTilt(time);
  final mean = _precession(eqj, time, false);
  final eqd = _nutation(mean, time, false);
  final tobl = et.tobl * deg2rad;
  final cosOb = math.cos(tobl), sinOb = math.sin(tobl);
  final ex = eqd[0];
  final ey = eqd[1] * cosOb + eqd[2] * sinOb;
  final xyproj = _hypot2(ex, ey);
  var elon = 0.0;
  if (xyproj > 0) {
    elon = rad2deg * math.atan2(ey, ex);
    if (elon < 0) elon += 360;
  }
  return elon;
}

// ---------------------------------------------------------------------------
// Rise and set
// ---------------------------------------------------------------------------

List<double> _spin(double angle, List<double> pos) {
  final angr = angle * deg2rad;
  final c = math.cos(angr);
  final s = math.sin(angr);
  return [c * pos[0] + s * pos[1], c * pos[1] - s * pos[0], pos[2]];
}

/// Equator(body, time, observer, ofdate = true, aberration = true) followed by
/// Horizon(time, observer, ra, dec) without refraction. Returns the altitude
/// (degrees) and the body's distance (AU).
({double altitude, double dist}) _altitudeOf(Body body, AstroTime time, Observer observer) {
  final gcObserver = _geoPos(time, observer);
  final gc = geoVector(body, time);
  final j2000 = [gc[0] - gcObserver[0], gc[1] - gcObserver[1], gc[2] - gcObserver[2]];
  final pos = _gyration(j2000, time, false);
  final xyproj = pos[0] * pos[0] + pos[1] * pos[1];
  final dist = math.sqrt(xyproj + pos[2] * pos[2]);
  if (xyproj == 0 && pos[2] == 0) throw StateError('Indeterminate sky coordinates');
  double ra, dec;
  if (xyproj == 0) {
    ra = 0;
    dec = pos[2] < 0 ? -90 : 90;
  } else {
    ra = rad2hour * math.atan2(pos[1], pos[0]);
    if (ra < 0) ra += 24;
    dec = rad2deg * math.atan2(pos[2], math.sqrt(xyproj));
  }
  // Horizon()
  final sinlat = math.sin(observer.latitude * deg2rad);
  final coslat = math.cos(observer.latitude * deg2rad);
  final sinlon = math.sin(observer.longitude * deg2rad);
  final coslon = math.cos(observer.longitude * deg2rad);
  final sindc = math.sin(dec * deg2rad);
  final cosdc = math.cos(dec * deg2rad);
  final sinra = math.sin(ra * hour2rad);
  final cosra = math.cos(ra * hour2rad);
  final uze = [coslat * coslon, coslat * sinlon, sinlat];
  final une = [-sinlat * coslon, -sinlat * sinlon, coslat];
  final uwe = [sinlon, -coslon, 0.0];
  final spinAngle = -15 * _siderealTime(time);
  final uz = _spin(spinAngle, uze);
  final un = _spin(spinAngle, une);
  final uw = _spin(spinAngle, uwe);
  final p = [cosdc * cosra, cosdc * sinra, sindc];
  final pz = p[0] * uz[0] + p[1] * uz[1] + p[2] * uz[2];
  final pn = p[0] * un[0] + p[1] * un[1] + p[2] * un[2];
  final pw = p[0] * uw[0] + p[1] * uw[1] + p[2] * uw[2];
  final proj = _hypot2(pn, pw);
  final zd = rad2deg * math.atan2(proj, pz);
  return (altitude: 90 - zd, dist: dist);
}

class QuadResult {
  final double t, dfDt;
  const QuadResult(this.t, this.dfDt);
}

QuadResult? _quadInterp(double tm, double dt, double fa, double fm, double fb) {
  final Q = (fb + fa) / 2 - fm;
  final R = (fb - fa) / 2;
  final S = fm;
  double x;
  if (Q == 0) {
    if (R == 0) return null;
    x = -S / R;
    if (x < -1 || x > 1) return null;
  } else {
    final u = R * R - 4 * Q * S;
    if (u <= 0) return null;
    final ru = math.sqrt(u);
    final x1 = (-R + ru) / (2 * Q);
    final x2 = (-R - ru) / (2 * Q);
    if (-1 <= x1 && x1 <= 1) {
      if (-1 <= x2 && x2 <= 1) return null;
      x = x1;
    } else if (-1 <= x2 && x2 <= 1) {
      x = x2;
    } else {
      return null;
    }
  }
  return QuadResult(tm + x * dt, (2 * Q * x + R) / dt);
}

/// Search(f, t1, t2, options): finds the ascending zero crossing of [f].
AstroTime? searchRoot(
  double Function(AstroTime) f,
  AstroTime t1,
  AstroTime t2, {
  double dtToleranceSeconds = 1,
  double? initF1,
  double? initF2,
  int iterLimit = 20,
}) {
  final dtDays = (dtToleranceSeconds / _secondsPerDay).abs();
  var f1 = (initF1 == null || initF1 == 0) ? f(t1) : initF1;
  var f2 = (initF2 == null || initF2 == 0) ? f(t2) : initF2;
  var fmid = double.nan;
  var iter = 0;
  var calcFmid = true;
  while (true) {
    if (++iter > iterLimit) throw StateError('Excessive iteration in Search()');
    final tmid = AstroTime.fromUt(t1.ut + 0.5 * (t2.ut - t1.ut));
    final dt = tmid.ut - t1.ut;
    if (dt.abs() < dtDays) return tmid;
    if (calcFmid) {
      fmid = f(tmid);
    } else {
      calcFmid = true;
    }
    final q = _quadInterp(tmid.ut, t2.ut - tmid.ut, f1, fmid, f2);
    if (q != null) {
      final tq = AstroTime.fromUt(q.t);
      final fq = f(tq);
      if (q.dfDt != 0) {
        if ((fq / q.dfDt).abs() < dtDays) return tq;
        final dtGuess = 1.2 * (fq / q.dfDt).abs();
        if (dtGuess < dt / 10) {
          final tleft = tq.addDays(-dtGuess);
          final tright = tq.addDays(dtGuess);
          if ((tleft.ut - t1.ut) * (tleft.ut - t2.ut) < 0) {
            if ((tright.ut - t1.ut) * (tright.ut - t2.ut) < 0) {
              final fleft = f(tleft);
              final fright = f(tright);
              if (fleft < 0 && fright >= 0) {
                f1 = fleft;
                f2 = fright;
                t1 = tleft;
                t2 = tright;
                fmid = fq;
                calcFmid = false;
                continue;
              }
            }
          }
        }
      }
    }
    if (f1 < 0 && fmid >= 0) {
      t2 = tmid;
      f2 = fmid;
      continue;
    }
    if (fmid < 0 && f2 >= 0) {
      t1 = tmid;
      f1 = fmid;
      continue;
    }
    return null;
  }
}

class _Ascent {
  final AstroTime tx, ty;
  final double ax, ay;
  const _Ascent(this.tx, this.ty, this.ax, this.ay);
}

_Ascent? _findAscent(int depth, double Function(AstroTime) altdiff, double maxDerivAlt, AstroTime t1, AstroTime t2, double a1, double a2) {
  if (a1 < 0.0 && a2 >= 0.0) return _Ascent(t1, t2, a1, a2);
  if (a1 >= 0.0 && a2 < 0.0) return null;
  if (depth > 17) throw StateError('Excessive recursion in rise/set ascent search.');
  final dt = t2.ut - t1.ut;
  if (dt * _secondsPerDay < 1.0) return null;
  final da = math.min(a1.abs(), a2.abs());
  if (da > maxDerivAlt * (dt / 2)) return null;
  final tmid = AstroTime.fromUt((t1.ut + t2.ut) / 2);
  final amid = altdiff(tmid);
  return _findAscent(1 + depth, altdiff, maxDerivAlt, t1, tmid, a1, amid) ??
      _findAscent(1 + depth, altdiff, maxDerivAlt, tmid, t2, amid, a2);
}

double _maxAltitudeSlope(Body body, double latitude) {
  final derivRa = body == Body.moon ? 4.5 : 0.8;
  final derivDec = body == Body.moon ? 8.2 : 0.5;
  final latrad = deg2rad * latitude;
  return (((360.0 / _solarDaysPerSiderealDay) - derivRa) * math.cos(latrad)).abs() + (derivDec * math.sin(latrad)).abs();
}

double _atmosphereDensity(double elevationMeters) {
  const p0 = 101325.0, t0 = 288.15, t1 = 216.65;
  double temperature, pressure;
  if (elevationMeters <= 11000.0) {
    temperature = t0 - 0.0065 * elevationMeters;
    pressure = p0 * math.pow(t0 / temperature, -5.25577);
  } else if (elevationMeters <= 20000.0) {
    temperature = t1;
    pressure = 22632.0 * math.exp(-0.00015768832 * (elevationMeters - 11000.0));
  } else {
    temperature = t1 + 0.001 * (elevationMeters - 20000.0);
    pressure = 5474.87 * math.pow(t1 / temperature, 34.16319);
  }
  return (pressure / temperature) / (p0 / t0);
}

double _horizonDipAngle(Observer observer, double metersAboveGround) {
  final phi = observer.latitude * deg2rad;
  final sinphi = math.sin(phi);
  final cosphi = math.cos(phi);
  final c = 1.0 / _hypot2(cosphi, sinphi * _earthFlattening);
  final s = c * (_earthFlattening * _earthFlattening);
  final htKm = (observer.height - metersAboveGround) / 1000.0;
  final ach = _earthEquatorialRadiusKm * c + htKm;
  final ash = _earthEquatorialRadiusKm * s + htKm;
  final radiusM = 1000.0 * _hypot2(ach * cosphi, ash * sinphi);
  final k = 0.175 * math.pow(1.0 - (6.5e-3 / 283.15) * (observer.height - (2.0 / 3.0) * metersAboveGround), 3.256);
  return rad2deg * -(math.sqrt(2 * (1 - k) * metersAboveGround / radiusM) / (1 - k));
}

/// SearchRiseSet(body, observer, direction, dateStart, limitDays). [direction]
/// is +1 for rise, -1 for set. Returns null when there is no event in range.
AstroTime? searchRiseSet(Body body, Observer observer, int direction, AstroTime dateStart, double limitDays) {
  final bodyRadiusAu = body == Body.sun ? _sunRadiusAu : _moonEquatorialRadiusAu;
  final density = _atmosphereDensity(observer.height);
  final dip = _horizonDipAngle(observer, 0.0);
  final targetAltitude = dip - (_refractionNearHorizon * density);

  const riseSetDt = 0.42;
  final maxDerivAlt = _maxAltitudeSlope(body, observer.latitude);
  double altdiff(AstroTime time) {
    final r = _altitudeOf(body, time, observer);
    final altitude = r.altitude + rad2deg * math.asin(bodyRadiusAu / r.dist);
    return direction * (altitude - targetAltitude);
  }

  final startTime = dateStart;
  var t1 = startTime;
  var t2 = startTime;
  var a1 = altdiff(t1);
  var a2 = a1;
  while (true) {
    if (limitDays < 0.0) {
      t1 = t2.addDays(-riseSetDt);
      a1 = altdiff(t1);
    } else {
      t2 = t1.addDays(riseSetDt);
      a2 = altdiff(t2);
    }
    final ascent = _findAscent(0, altdiff, maxDerivAlt, t1, t2, a1, a2);
    if (ascent != null) {
      final time = searchRoot(altdiff, ascent.tx, ascent.ty, dtToleranceSeconds: 0.1, initF1: ascent.ax, initF2: ascent.ay);
      if (time != null) {
        if (limitDays < 0.0) {
          if (time.ut < startTime.ut + limitDays) return null;
        } else {
          if (time.ut > startTime.ut + limitDays) return null;
        }
        return time;
      }
      throw StateError('Rise/set search failed after finding ascent');
    }
    if (limitDays < 0.0) {
      if (t1.ut < startTime.ut + limitDays) return null;
      t2 = t1;
      a2 = a1;
    } else {
      if (t2.ut > startTime.ut + limitDays) return null;
      t1 = t2;
      a1 = a2;
    }
  }
}
