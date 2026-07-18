package core;

import core.AppModel.Route;

/**
  The URL is just a projection of `Route`. Both directions live here, DOM-free,
  so the mapping is provable by test rather than by clicking around.
**/
class Routes {
  public static function parse(hash:String):Route {
    var path = normalize(hash);
    if (StringTools.startsWith(path, 'card/')) {
      var id = path.substr('card/'.length);
      return id == '' ? Feed : Detail(id);
    }
    return switch path {
      case 'serendipity': Serendipity;
      case 'archive': Archive;
      case 'trash': Trash;
      case 'settings': Settings;
      case 'signin': Signin;
      case 'signup': Signup;
      default: Feed;
    }
  }

  public static function print(route:Route):String
    return '#/' + switch route {
      case Feed: '';
      case Serendipity: 'serendipity';
      case Archive: 'archive';
      case Trash: 'trash';
      case Settings: 'settings';
      case Signin: 'signin';
      case Signup: 'signup';
      case Detail(id): 'card/' + id;
    }

  /** `#/archive`, `/archive`, `archive/` and `` all mean the same thing. */
  static function normalize(hash:String):String {
    var path = hash;
    if (StringTools.startsWith(path, '#')) path = path.substr(1);
    while (StringTools.startsWith(path, '/'))
      path = path.substr(1);
    while (StringTools.endsWith(path, '/'))
      path = path.substr(0, path.length - 1);
    return path;
  }
}
