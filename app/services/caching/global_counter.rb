module Caching
  class GlobalCounter
    def initialize(
      scope: 'default',
      expire_in: nil,
      storage: Caching::RedisStore,
      default_value: 0
    )
      @expire_in = expire_in
      @scope = scope
      @cache = storage.new(key)
      @default_value = default_value
    end

    def set(n)
      cache.write(n)
      count
    end

    def count
      cache.fetch { default_value }.to_i
    end

    def increment!
      cache.write(count + 1)
      count
    end

    def reset!
      cache.delete
      count
    end

    private

    attr_reader :cache, :scope, :default_value

    def key
      @key ||= "#{self.class.name}.#{scope}"
    end
  end
end
