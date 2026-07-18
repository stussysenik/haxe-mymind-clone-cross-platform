package core;

import tink.pure.List;

/**
  The card taxonomy the backend enriches into. `Other` keeps an unrecognised
  wire value as data instead of dropping the card, and keeps `switch` on
  CardType exhaustive as the backend grows new types.
**/
enum CardType {
  Article;
  Image;
  Note;
  Product;
  Book;
  Video;
  Social;
  Movie;
  Audio;
  Other(raw:String);
}

enum Enrichment {
  Pending;
  Done;
  Failed;
}

typedef Metadata = {
  final ?domain:String;
  final ?favicon:String;
  final ?siteName:String;
  final ?imageWidth:Int;
  final ?imageHeight:Int;
}

/**
  A card exactly as the API models it. Every optional is `Null` because the
  wire format omits absent fields rather than sending null.
**/
@:structInit
class Card {
  public final id:String;
  public final userId:String;
  public final type:CardType;
  public final title:Null<String>;
  public final content:Null<String>;
  public final url:Null<String>;
  public final imageUrl:Null<String>;
  public final tags:List<String>;
  public final metadata:Metadata;
  public final dupeCount:Int;
  public final enrichment:Enrichment;
  public final createdAt:String;
  public final updatedAt:String;
  public final archivedAt:Null<String>;
  public final deletedAt:Null<String>;
  public final score:Null<Float>;

  /** Every card must render *something*, even before enrichment lands. */
  public function displayTitle():String {
    if (title != null && title.length > 0) return title;
    if (content != null && content.length > 0) return truncate(content, 120);
    if (metadata.domain != null) return metadata.domain;
    if (url != null) return url;
    return 'Untitled';
  }

  /** Copy-with, so transitions never mutate a card in place. */
  public function with(changes:{
    ?title:String,
    ?content:String,
    ?tags:List<String>,
    ?archivedAt:Null<String>,
    ?deletedAt:Null<String>
  }):Card {
    return {
      id: id,
      userId: userId,
      type: type,
      title: changes.title != null ? changes.title : title,
      content: changes.content != null ? changes.content : content,
      url: url,
      imageUrl: imageUrl,
      tags: changes.tags != null ? changes.tags : tags,
      metadata: metadata,
      dupeCount: dupeCount,
      enrichment: enrichment,
      createdAt: createdAt,
      updatedAt: updatedAt,
      archivedAt: Reflect.hasField(changes, 'archivedAt') ? changes.archivedAt : archivedAt,
      deletedAt: Reflect.hasField(changes, 'deletedAt') ? changes.deletedAt : deletedAt,
      score: score
    };
  }

  static function truncate(s:String, max:Int):String {
    var clean = StringTools.trim(s);
    return clean.length <= max ? clean : clean.substr(0, max) + '…';
  }
}

typedef CardPage = {
  final cards:List<Card>;
  final total:Int;
}

@:structInit
class SearchResult {
  public final cards:List<Card>;
  public final exactIds:List<String>;

  /** Exact matches sort above semantic ones. */
  public function isExact(id:String):Bool {
    return exactIds.exists(i -> i == id);
  }
}

/** A named saved filter. Shaped like the server's `space` table so the
    client-local persistence can be swapped for HTTP routes unchanged. */
typedef Space = {
  final id:String;
  final name:String;
  final ?type:CardType;
  final tags:List<String>;
  final ?query:String;
}

enum AuthState {
  SignedOut;
  Guest;
  SignedIn(token:String);
  SessionExpired;
}

enum ApiError {
  Unauthorized;
  Network(message:String);
  Status(code:Int, body:String);
  Malformed(message:String);
}
