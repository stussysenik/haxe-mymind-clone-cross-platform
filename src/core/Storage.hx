package core;

/** Key/value persistence seam: localStorage on web, Preferences on iOS,
    an in-memory map in tests. */
interface Storage {
  function get(key:String):Null<String>;
  function set(key:String, value:String):Void;
  function remove(key:String):Void;
}

class MemoryStorage implements Storage {
  final values = new Map<String, String>();

  public function new() {}

  public function get(key:String):Null<String>
    return values.exists(key) ? values[key] : null;

  public function set(key:String, value:String):Void
    values[key] = value;

  public function remove(key:String):Void
    values.remove(key);
}
