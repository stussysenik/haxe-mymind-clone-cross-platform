package core;

import core.Http;
import core.Model;
import tink.core.Error;
import tink.core.Noise;
import tink.core.Outcome;
import tink.core.Promise;

enum View {
  Active;
  Archived;
  Deleted;
}

typedef CardQuery = {
  final view:View;
  final ?type:CardType;
  final ?tag:String;
  final ?limit:Int;
  final ?offset:Int;
}

typedef NewCard = {
  final type:CardType;
  final ?url:String;
  final ?title:String;
  final ?content:String;
  final ?imageUrl:String;
}

typedef CardEdit = {
  final ?title:String;
  final ?content:String;
  final ?tags:Array<String>;
}

/**
  Typed wrapper over the 15-endpoint mymind-api surface. Holds the bearer
  token; a 401 becomes `Unauthorized` so the shell can drop the session.
**/
class Api {
  final base:String;
  final http:Http;

  public final token:Null<String>;

  public function new(base:String, http:Http, ?token:String) {
    this.base = base;
    this.http = http;
    this.token = token;
  }

  /** Same endpoints, new credentials. */
  public function withToken(?token:String):Api {
    return new Api(base, http, token);
  }

  // --- auth ---

  public function signup(email:String, password:String):Promise<String>
    return post('/v1/auth/signup', credentials(email, password)).next(Decode.token);

  public function signin(email:String, password:String):Promise<String>
    return post('/v1/auth/signin', credentials(email, password)).next(Decode.token);

  // --- cards ---

  public function cards(q:CardQuery):Promise<CardPage> {
    var params = ['view=' + viewParam(q.view)];
    if (q.type != null) params.push('type=' + typeParam(q.type));
    if (q.tag != null) params.push('tag=' + StringTools.urlEncode(q.tag));
    if (q.limit != null) params.push('limit=' + q.limit);
    if (q.offset != null) params.push('offset=' + q.offset);
    return send('GET', '/v1/cards?' + params.join('&')).next(Decode.cardPage);
  }

  public function card(id:String):Promise<Card>
    return send('GET', '/v1/cards/$id').next(Decode.card);

  public function create(card:NewCard):Promise<Card> {
    var body:haxe.DynamicAccess<Dynamic> = {'type': typeParam(card.type)};
    if (card.url != null) body['url'] = card.url;
    if (card.title != null) body['title'] = card.title;
    if (card.content != null) body['content'] = card.content;
    if (card.imageUrl != null) body['image_url'] = card.imageUrl;
    return post('/v1/cards', haxe.Json.stringify(body)).next(Decode.card);
  }

  public function update(id:String, edit:CardEdit):Promise<Card> {
    var body:haxe.DynamicAccess<Dynamic> = {};
    if (edit.title != null) body['title'] = edit.title;
    if (edit.content != null) body['content'] = edit.content;
    if (edit.tags != null) body['tags'] = edit.tags;
    return send('PATCH', '/v1/cards/$id', haxe.Json.stringify(body)).next(Decode.card);
  }

  public function archive(id:String):Promise<Noise>
    return post('/v1/cards/$id/archive').next(_ -> Noise);

  public function restore(id:String):Promise<Noise>
    return post('/v1/cards/$id/restore').next(_ -> Noise);

  public function delete(id:String):Promise<Noise>
    return send('DELETE', '/v1/cards/$id').next(_ -> Noise);

  public function similar(id:String, k = 6):Promise<Array<Card>>
    return send('GET', '/v1/cards/$id/similar?k=$k').next(Decode.cardList);

  public function search(query:String):Promise<SearchResult>
    return send('GET', '/v1/search?q=' + StringTools.urlEncode(query)).next(Decode.searchResult);

  // --- guest mode (no bearer) ---

  public function publicFeed(limit = 40, offset = 0):Promise<CardPage>
    return send('GET', '/v1/public/feed?limit=$limit&offset=$offset', null, false).next(Decode.cardPage);

  public function publicSearch(query:String):Promise<SearchResult>
    return send('GET', '/v1/public/search?q=' + StringTools.urlEncode(query), null, false).next(Decode.searchResult);

  public function publicCard(id:String):Promise<Card>
    return send('GET', '/v1/public/cards/$id', null, false).next(Decode.card);

  // --- plumbing ---

  function post(path:String, ?body:String):Promise<String>
    return send('POST', path, body);

  function send(method:String, path:String, ?body:String, authenticated = true):Promise<String> {
    var headers = new Map<String, String>();
    if (body != null) headers['Content-Type'] = 'application/json';
    if (authenticated && token != null) headers['Authorization'] = 'Bearer $token';

    return http.request({method: method, url: base + path, headers: headers, body: body})
      .next(function(res):Outcome<String, Error> {
        return switch res.status {
          case 401: Failure(Error.withData(401, 'session expired', ApiError.Unauthorized));
          case s if (s >= 200 && s < 300): Success(res.body);
          case s: Failure(Error.withData(s, 'request failed', ApiError.Status(s, res.body)));
        }
      });
  }

  static function credentials(email:String, password:String):String
    return haxe.Json.stringify({email: email, password: password});

  static function viewParam(v:View):String
    return switch v {
      case Active: 'active';
      case Archived: 'archived';
      case Deleted: 'deleted';
    }

  public static function typeParam(t:CardType):String
    return switch t {
      case Article: 'article';
      case Image: 'image';
      case Note: 'note';
      case Product: 'product';
      case Book: 'book';
      case Video: 'video';
      case Social: 'social';
      case Movie: 'movie';
      case Audio: 'audio';
      case Other(raw): raw;
    }
}
