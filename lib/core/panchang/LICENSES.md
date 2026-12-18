# Licences for the ported Panchang code

The files in `lib/core/panchang/` are a Dart port of two MIT-licensed JavaScript
libraries, as used by the website (`arjun-guruji-web`), plus the website's own
Panchang conventions. The structure follows the originals so they can be
compared side by side.

## astronomy-engine 2.1.19 (astronomy.js)

Ported into `astronomy/astronomy.dart`; the tables in `astronomy/vsop_earth.dart`
and `astronomy/moon_terms.dart` are generated from it
(`tool/panchang_fixtures/gen_astronomy_tables.mjs`).

    MIT License

    Copyright (c) 2019-2023 Don Cross <cosinekitty@gmail.com>

    Permission is hereby granted, free of charge, to any person obtaining a copy
    of this software and associated documentation files (the "Software"), to deal
    in the Software without restriction, including without limitation the rights
    to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
    copies of the Software, and to permit persons to whom the Software is
    furnished to do so, subject to the following conditions:

    The above copyright notice and this permission notice shall be included in all
    copies or substantial portions of the Software.

    THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
    IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
    FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
    AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
    LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
    OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
    SOFTWARE.

## @ishubhamx/panchangam-js 3.0.0

Ported into `panchangam.dart` (rise/set, masa, transitions, Lahiri ayanamsa,
tithi, nakshatra, yoga, karana, rashi, ayana/ritu, Rahu Kaal, Yamaganda,
Gulika, Abhijit and the name tables). The package is published under the MIT
License (https://github.com/ishubhamx/Hindu-Panchangam-Legal); it names no
copyright holder in its distributed files. The MIT permission notice above
applies to this port of its code.
