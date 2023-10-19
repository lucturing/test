module Limits
  class Sync
    class SyncError < StandardError
    end
    attr_reader :limit_restriction
    delegate :limited_object, to: :limit_restriction, allow_nil: true

    def initialize(limit_restriction:)
      @limit_restriction = limit_restriction
    end

    def process(autoverify: true)
      return false unless limited_object.is_a?(Card)
      Syncers::Card.new(card: limited_object).process(autoverify: autoverify)
    end
  end
end
