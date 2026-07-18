package core;

import core.Api.NewCard;

/**
  Turns whatever was pasted into the add box into a draft card: an image URL
  becomes an image, any other URL a link, everything else a note. The backend
  enriches from there — detection only has to pick the right door.
**/
class Capture {
  public static function detect(input:String):NewCard {
    var text = StringTools.trim(input);
    if (isUrl(text))
      return isImageUrl(text)
        ? {type: Image, imageUrl: text}
        : {type: Article, url: text};
    return {type: Note, content: text};
  }

  static function isUrl(s:String):Bool {
    if (!(StringTools.startsWith(s, 'http://') || StringTools.startsWith(s, 'https://')))
      return false;
    // one token only: anything with whitespace is prose that mentions a link
    return s.indexOf(' ') < 0 && s.indexOf('\n') < 0;
  }

  static function isImageUrl(s:String):Bool {
    var path = s.split('?')[0].split('#')[0].toLowerCase();
    for (ext in ['.png', '.jpg', '.jpeg', '.gif', '.webp', '.avif', '.svg'])
      if (StringTools.endsWith(path, ext)) return true;
    return false;
  }
}
