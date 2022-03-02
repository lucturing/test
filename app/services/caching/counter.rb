module Caching
  class Counter < Caching::GlobalCounter
    def initialize(
      record,
      scope: 'default',
      expire_in: nil,
      storage: Caching::RedisStore,
      default_value: 0
    )
      @expire_in = expire_in
      @scope = scope
      @record = record
      @default_value = default_value
      @cache = storage.new(key)
    end

    private

    attr_reader :record

    def key
      @key ||= "#{self.class.name}.#{record.class.name}.#{record.id}.#{scope}"
    end
  end
end
