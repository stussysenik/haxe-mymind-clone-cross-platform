package core;

import core.Model;

/**
  JSON → typed model. Deliberately tolerant: the API omits optional fields
  rather than sending null, and may grow fields (e.g. `embedding`) the client
  has no use for.
**/
class Decode {
  public static function card(json:String):Card {
    return cardFrom(parse(json));
  }

  public static function cardPage(json:String):CardPage {
    var raw = parse(json);
    return {
      cards: cardsFrom(raw.cards),
      total: raw.total != null ? Std.int(raw.total) : 0
    };
  }

  public static function cardList(json:String):Array<Card> {
    return cardsFrom(parse(json).cards);
  }

  public static function searchResult(json:String):SearchResult {
    var raw = parse(json);
    return {
      cards: cardsFrom(raw.cards),
      exactIds: raw.exact_ids != null ? (raw.exact_ids : Array<String>) : []
    };
  }

  public static function token(json:String):String {
    var raw = parse(json);
    if (raw.token == null) throw 'response carried no token';
    return raw.token;
  }

  public static function cardType(raw:Null<String>):CardType {
    return switch raw {
      case 'article': Article;
      case 'image': Image;
      case 'note': Note;
      case 'product': Product;
      case 'book': Book;
      case 'video': Video;
      case 'social': Social;
      case 'movie': Movie;
      case 'audio': Audio;
      case null: Note;
      case other: Other(other);
    }
  }

  public static function enrichment(raw:Null<String>):Enrichment {
    return switch raw {
      case 'done': Done;
      case 'failed': Failed;
      default: Pending;
    }
  }

  static function cardsFrom(raw:Null<Array<Dynamic>>):Array<Card> {
    return raw == null ? [] : [for (c in raw) cardFrom(c)];
  }

  static function cardFrom(o:Dynamic):Card {
    var meta:Dynamic = o.metadata != null ? o.metadata : {};
    return {
      id: str(o.id),
      userId: str(o.user_id),
      type: cardType(o.type),
      title: o.title,
      content: o.content,
      url: o.url,
      imageUrl: o.image_url,
      tags: o.tags != null ? (o.tags : Array<String>) : [],
      metadata: {
        domain: meta.domain,
        favicon: meta.favicon,
        siteName: meta.site_name,
        imageWidth: meta.image_width,
        imageHeight: meta.image_height
      },
      dupeCount: o.dupe_count != null ? Std.int(o.dupe_count) : 1,
      enrichment: enrichment(o.enrichment_status),
      createdAt: str(o.created_at),
      updatedAt: str(o.updated_at),
      archivedAt: o.archived_at,
      deletedAt: o.deleted_at,
      score: o.score
    };
  }

  static function str(v:Dynamic):String {
    return v == null ? '' : Std.string(v);
  }

  static function parse(json:String):Dynamic {
    return try haxe.Json.parse(json) catch (e:Dynamic) throw 'malformed JSON: $e';
  }
}
