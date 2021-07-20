module Caching
  class Counter
    def initialize(
      record,
      scope: 'default',
      expire_in: nil,
      storage: Caching::RedisStore
    )
      @expire_in = expire_in
      @scope = scope
      @record = record
      @cache = storage.new(key)
    end

    def set(n)
      cache.write(n)
      count
    end

    def count
      cache.fetch { 0 }.to_i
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

    attr_reader :record, :cache, :scope

    def key
      @key ||= "#{self.class.name}.#{record.class.name}.#{record.id}.#{scope}"
    end
  end
end
