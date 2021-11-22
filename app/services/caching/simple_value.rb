module Caching
  class SimpleValue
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

    def reset!
      cache.delete
      nil
    end

    private

    attr_reader :cache, :key, :expire_in
  end
end
