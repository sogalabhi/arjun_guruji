/// The picture shown for a lyrics category (and for every song in it).
String lyricsCategoryImage(String category) {
  switch (category.toLowerCase()) {
    case 'ನಿತ್ಯ ಭಜನೆಗಳು':
      return 'https://firebasestorage.googleapis.com/v0/b/arjun-guruji-app.appspot.com/o/Gallery%2F12.jpg?alt=media&token=e303f0bc-9117-49ba-ac8f-46cc6f7ab17e';
    case 'ಇತರೆ':
      return 'https://firebasestorage.googleapis.com/v0/b/arjun-guruji-app.appspot.com/o/Gallery%2F17.jpg?alt=media&token=9484a469-da31-4ab8-be68-7a1e02abd384';
    case 'ಆರತಿ':
    default:
      return 'https://firebasestorage.googleapis.com/v0/b/arjun-guruji-app.appspot.com/o/Gallery%2Faarti.png?alt=media&token=3b5d2065-f4a2-40cd-8456-c560a86b474f';
  }
}
