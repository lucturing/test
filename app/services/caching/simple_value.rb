module Caching
  class SimpleValue
    attr_reader :cache, :key, :expire_in

    def initialize(key, expire_in: nil, storage: Caching::RedisStore)
      @provided_key = key
      @expire_in = expire_in
      @cache = storage.new(key)
    end

    def value
      cache.read
    end

    def set(val)
      cache.write(val, expire_in: expire_in)
    end

    def fetch(&blk)
      cache.fetch(expire_in: expire_in) { blk.call }
    end

    def fetch_no_nil(&blk)
      return value if value.present?
      v = blk.call
      set(v) if v
      v
    end

    def reset!
      cache.delete
      nil
    end
  end
end
